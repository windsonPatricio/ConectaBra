package br.com.conectaobra.service;

import br.com.conectaobra.domain.entity.*;
import br.com.conectaobra.domain.enums.*;
import br.com.conectaobra.dto.*;
import br.com.conectaobra.repository.*;

import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.util.UUID;

@Service
public class AvaliacaoService {

    private final UsuarioRepository usuarioRepository;
    private final SolicitacaoServicoRepository solicitacaoRepository;
    private final PerfilProfissionalRepository perfilRepository;
    private final AvaliacaoRepository avaliacaoRepository;

    public AvaliacaoService(
            UsuarioRepository usuarioRepository,
            SolicitacaoServicoRepository solicitacaoRepository,
            PerfilProfissionalRepository perfilRepository,
            AvaliacaoRepository avaliacaoRepository
    ) {
        this.usuarioRepository = usuarioRepository;
        this.solicitacaoRepository = solicitacaoRepository;
        this.perfilRepository = perfilRepository;
        this.avaliacaoRepository = avaliacaoRepository;
    }

    @Transactional
    public AvaliacaoResponse criar(
            UUID clienteId,
            UUID solicitacaoId,
            CriarAvaliacaoRequest request
    ) {

        // 1. Validar o cliente autenticado.
        Usuario cliente = usuarioRepository.findById(clienteId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Cliente não encontrado."
                ));

        if (!Boolean.TRUE.equals(cliente.getAtivo())) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "Sua conta está inativa."
            );
        }

        if (cliente.getTipo() != TipoUsuario.CLIENTE) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "Somente clientes podem avaliar serviços."
            );
        }

        // 2. Buscar solicitação pertencente ao cliente.
        SolicitacaoServico solicitacao =
                solicitacaoRepository.findByIdAndCliente_Id(
                        solicitacaoId,
                        clienteId
                ).orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Solicitação não encontrada."
                ));

        // 3. Verificar se o serviço foi concluído.
        if (solicitacao.getStatus() != StatusSolicitacao.CONCLUIDA) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "Somente serviços concluídos podem receber avaliações."
            );
        }

        // 4. Validar a nota.
        if (request.nota() == null
                || request.nota() < 1
                || request.nota() > 5) {

            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "A nota deve estar entre 1 e 5."
            );
        }

        // 5. Impedir avaliações duplicadas.
        if (avaliacaoRepository.existsBySolicitacao_Id(solicitacaoId)) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "Esta solicitação já possui uma avaliação."
            );
        }

        // 6. Normalizar o comentário.
        String comentario = request.comentario();

        if (comentario != null) {
            comentario = comentario.trim();

            if (comentario.isBlank()) {
                comentario = null;
            }
        }

        // 7. Criar a avaliação.
        Avaliacao avaliacao = new Avaliacao(
                solicitacao,
                cliente,
                solicitacao.getProfissional(),
                request.nota(),
                comentario
        );

        // 8. Salvar e tratar eventual duplicidade no banco.
        try {
            avaliacao = avaliacaoRepository.saveAndFlush(avaliacao);
        } catch (DataIntegrityViolationException e) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "Esta solicitação já possui uma avaliação."
            );
        }

        return converter(avaliacao);
    }

    @Transactional(readOnly = true)
        public StatusAvaliacaoResponse obterStatus(
                UUID usuarioId,
                UUID solicitacaoId
        ) {

        Usuario usuario = usuarioRepository.findById(usuarioId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Usuário não encontrado."
                ));

        if (!Boolean.TRUE.equals(usuario.getAtivo())) {
                throw new ResponseStatusException(
                        HttpStatus.FORBIDDEN,
                        "Sua conta está inativa."
                );
        }

        SolicitacaoServico solicitacao = solicitacaoRepository
                .findById(solicitacaoId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Solicitação não encontrada."
                ));

        boolean administrador = usuario.getTipo() == TipoUsuario.ADMIN;

        boolean cliente = solicitacao.getCliente()
                .getId().equals(usuarioId);

        boolean profissional = solicitacao.getProfissional()
                .getUsuario().getId().equals(usuarioId);

        if (!administrador && !cliente && !profissional) {
                throw new ResponseStatusException(
                        HttpStatus.FORBIDDEN,
                        "Você não tem permissão para consultar esta avaliação."
                );
        }

        var avaliacao = avaliacaoRepository
                .findBySolicitacao_Id(solicitacaoId);

        return new StatusAvaliacaoResponse(
                avaliacao.isPresent(),
                avaliacao.map(this::converter).orElse(null)
        );
        }

    @Transactional(readOnly = true)
    public ResumoAvaliacoesResponse listarPorProfissional(
            UUID profissionalId,
            Pageable pageable
    ) {

        // 1. Verificar se o profissional existe.
        perfilRepository.findById(profissionalId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Profissional não encontrado."
                ));

        // 2. Buscar somente avaliações visíveis.
        Page<AvaliacaoResponse> avaliacoes =
                avaliacaoRepository
                        .findByProfissional_IdAndVisivelTrue(
                                profissionalId,
                                pageable
                        )
                        .map(this::converter);

        // 3. Calcular a média e a quantidade.
        Double media =
                avaliacaoRepository.calcularMediaPorProfissional(
                        profissionalId
                );

        long total =
                avaliacaoRepository.countByProfissional_IdAndVisivelTrue(
                        profissionalId
                );

        return new ResumoAvaliacoesResponse(
                media != null ? media : 0.0,
                total,
                avaliacoes
        );
    }

    private AvaliacaoResponse converter(Avaliacao avaliacao) {
        return new AvaliacaoResponse(
                avaliacao.getId(),
                avaliacao.getSolicitacao().getId(),
                avaliacao.getNota(),
                avaliacao.getComentario(),
                avaliacao.getCriadaEm()
        );
    }
}