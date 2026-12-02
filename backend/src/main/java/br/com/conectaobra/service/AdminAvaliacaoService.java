package br.com.conectaobra.service;

import br.com.conectaobra.domain.entity.Avaliacao;
import br.com.conectaobra.domain.entity.HistoricoModeracaoAvaliacao;
import br.com.conectaobra.domain.entity.Usuario;
import br.com.conectaobra.domain.enums.TipoUsuario;
import br.com.conectaobra.dto.AdminAvaliacaoResponse;
import br.com.conectaobra.dto.HistoricoModeracaoAvaliacaoResponse;
import br.com.conectaobra.dto.ModeracaoAvaliacaoRequest;
import br.com.conectaobra.repository.AvaliacaoRepository;
import br.com.conectaobra.repository.HistoricoModeracaoAvaliacaoRepository;
import br.com.conectaobra.repository.UsuarioRepository;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;
import java.util.UUID;

@Service
public class AdminAvaliacaoService {

    private final AvaliacaoRepository avaliacaoRepository;
    private final UsuarioRepository usuarioRepository;
    private final HistoricoModeracaoAvaliacaoRepository historicoRepository;

    public AdminAvaliacaoService(
            AvaliacaoRepository avaliacaoRepository,
            UsuarioRepository usuarioRepository,
            HistoricoModeracaoAvaliacaoRepository historicoRepository) {
        this.avaliacaoRepository = avaliacaoRepository;
        this.usuarioRepository = usuarioRepository;
        this.historicoRepository = historicoRepository;
    }

    @Transactional(readOnly = true)
    public Page<AdminAvaliacaoResponse> listar(
            UUID administradorId,
            Boolean visivel,
            Pageable pageable) {

        validarAdministrador(administradorId);

        Page<Avaliacao> avaliacoes;

        if (visivel == null) {
            avaliacoes = avaliacaoRepository.findAll(pageable);
        } else {
            avaliacoes = avaliacaoRepository.findByVisivel(visivel, pageable);
        }

        return avaliacoes.map(this::converterAvaliacao);
    }

    @Transactional
    public AdminAvaliacaoResponse moderar(
            UUID administradorId,
            UUID avaliacaoId,
            ModeracaoAvaliacaoRequest request) {

        Usuario administrador = validarAdministrador(administradorId);

        if (request == null || request.visivel() == null) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Informe a visibilidade desejada."
            );
        }

        if (request.motivo() == null || request.motivo().isBlank()) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Informe o motivo da moderação."
            );
        }

        String motivo = request.motivo().trim();

        if (motivo.length() > 1000) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "O motivo deve ter no máximo 1000 caracteres."
            );
        }

        Avaliacao avaliacao = avaliacaoRepository.findById(avaliacaoId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Avaliação não encontrada."
                ));

        boolean visibilidadeAnterior =
                Boolean.TRUE.equals(avaliacao.getVisivel());

        boolean visibilidadeNova = request.visivel();

        if (visibilidadeAnterior == visibilidadeNova) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "A avaliação já possui essa visibilidade."
            );
        }

        avaliacao.setVisivel(visibilidadeNova);
        avaliacaoRepository.save(avaliacao);

        HistoricoModeracaoAvaliacao historico =
                new HistoricoModeracaoAvaliacao(
                        avaliacao,
                        administrador,
                        visibilidadeAnterior,
                        visibilidadeNova,
                        motivo
                );

        historicoRepository.save(historico);

        return converterAvaliacao(avaliacao);
    }

    @Transactional(readOnly = true)
    public List<HistoricoModeracaoAvaliacaoResponse> listarHistorico(
            UUID administradorId,
            UUID avaliacaoId) {

        validarAdministrador(administradorId);

        if (!avaliacaoRepository.existsById(avaliacaoId)) {
            throw new ResponseStatusException(
                    HttpStatus.NOT_FOUND,
                    "Avaliação não encontrada."
            );
        }

        return historicoRepository
                .findByAvaliacao_IdOrderByCriadoEmDesc(avaliacaoId)
                .stream()
                .map(this::converterHistorico)
                .toList();
    }

    private Usuario validarAdministrador(UUID administradorId) {

        Usuario administrador = usuarioRepository.findById(administradorId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.FORBIDDEN,
                        "Administrador não encontrado."
                ));

        if (!TipoUsuario.ADMIN.equals(administrador.getTipo())
                || !Boolean.TRUE.equals(administrador.getAtivo())) {

            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "Acesso permitido somente para administradores ativos."
            );
        }

        return administrador;
    }

    private AdminAvaliacaoResponse converterAvaliacao(Avaliacao avaliacao) {

        return new AdminAvaliacaoResponse(
                avaliacao.getId(),
                avaliacao.getSolicitacao().getId(),
                avaliacao.getCliente().getId(),
                avaliacao.getCliente().getNome(),
                avaliacao.getProfissional().getId(),
                avaliacao.getProfissional().getUsuario().getNome(),
                avaliacao.getNota(),
                avaliacao.getComentario(),
                avaliacao.getVisivel(),
                avaliacao.getCriadaEm()
        );
    }

    private HistoricoModeracaoAvaliacaoResponse converterHistorico(
            HistoricoModeracaoAvaliacao historico) {

        return new HistoricoModeracaoAvaliacaoResponse(
                historico.getId(),
                historico.getAvaliacao().getId(),
                historico.getAdministrador().getId(),
                historico.getAdministrador().getNome(),
                historico.getVisibilidadeAnterior(),
                historico.getVisibilidadeNova(),
                historico.getMotivo(),
                historico.getCriadoEm()
        );
    }
}