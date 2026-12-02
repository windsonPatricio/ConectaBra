package br.com.conectaobra.service;

import br.com.conectaobra.domain.entity.*;
import br.com.conectaobra.domain.enums.*;
import br.com.conectaobra.dto.CriarSolicitacaoRequest;
import br.com.conectaobra.dto.SolicitacaoResponse;
import br.com.conectaobra.repository.*;
import br.com.conectaobra.dto.HistoricoSolicitacaoResponse;
import java.util.List;

import br.com.conectaobra.dto.AnexoSolicitacaoResponse;
import br.com.conectaobra.dto.CancelarSolicitacaoRequest;

import org.springframework.web.multipart.MultipartFile;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;

@Service
public class SolicitacaoServicoService {

    private final UsuarioRepository usuarioRepository;
    private final PerfilProfissionalRepository perfilRepository;
    private final CategoriaServicoRepository categoriaRepository;
    private final ProfissionalCategoriaRepository associacaoRepository;
    private final SolicitacaoServicoRepository solicitacaoRepository;
    private final HistoricoSolicitacaoRepository historicoRepository;
    private final AnexoSolicitacaoRepository anexoRepository;
    private final AnexoSolicitacaoStorageService anexoStorage;
    private final NotificacaoService notificacaoService;

    public SolicitacaoServicoService(
            UsuarioRepository usuarioRepository,
            PerfilProfissionalRepository perfilRepository,
            CategoriaServicoRepository categoriaRepository,
            ProfissionalCategoriaRepository associacaoRepository,
            SolicitacaoServicoRepository solicitacaoRepository,
            HistoricoSolicitacaoRepository historicoRepository,
            AnexoSolicitacaoRepository anexoRepository,
            AnexoSolicitacaoStorageService anexoStorage,
            NotificacaoService notificacaoService)  {

        this.usuarioRepository = usuarioRepository;
        this.perfilRepository = perfilRepository;
        this.categoriaRepository = categoriaRepository;
        this.associacaoRepository = associacaoRepository;
        this.solicitacaoRepository = solicitacaoRepository;
        this.historicoRepository = historicoRepository;
        this.anexoRepository = anexoRepository;
        this.anexoStorage = anexoStorage;
        this.notificacaoService = notificacaoService;
    }

    @Transactional
    public SolicitacaoResponse criar(
            java.util.UUID clienteId,
            CriarSolicitacaoRequest request) {

        // 1. Buscar e validar o cliente.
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
                    "Somente clientes podem criar solicitações."
            );
        }

        // 2. Validar os campos de texto.
        String descricao = normalizarTexto(
                request.descricao(),
                "Informe a descrição do serviço.",
                5000,
                "A descrição deve ter no máximo 5000 caracteres."
        );

        String localServico = normalizarTexto(
                request.localServico(),
                "Informe o local do serviço.",
                1000,
                "O local deve ter no máximo 1000 caracteres."
        );

        // 3. Buscar e validar o profissional.
        PerfilProfissional profissional = perfilRepository
                .findById(request.profissionalId())
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Profissional não encontrado."
                ));

        boolean profissionalDisponivel =
                profissional.getSituacao() == SituacaoProfissional.ATIVO
                && Boolean.TRUE.equals(profissional.getUsuario().getAtivo())
                && profissional.getUsuario().getTipo() == TipoUsuario.PROFISSIONAL;

        if (!profissionalDisponivel) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "O profissional não está disponível para receber solicitações."
            );
        }

        // 4. Buscar e validar a categoria.
        CategoriaServico categoria = categoriaRepository
                .findById(request.categoriaId())
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Categoria não encontrada."
                ));

        if (!Boolean.TRUE.equals(categoria.getAtiva())) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "A categoria selecionada está inativa."
            );
        }

        // 5. Verificar se o profissional oferece essa categoria.
        boolean ofereceCategoria =
                associacaoRepository
                        .existsByProfissional_IdAndCategoria_Id(
                                profissional.getId(),
                                categoria.getId()
                        );

        if (!ofereceCategoria) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "O profissional não oferece a categoria selecionada."
            );
        }

        // 6. Criar solicitação.
        SolicitacaoServico solicitacao = new SolicitacaoServico(
                cliente,
                profissional,
                categoria,
                descricao,
                localServico
        );

        solicitacao = solicitacaoRepository.save(solicitacao);

        // 7. Registrar o primeiro histórico.
        HistoricoSolicitacao historico = new HistoricoSolicitacao(
                solicitacao,
                null,
                StatusSolicitacao.PENDENTE,
                cliente,
                "Solicitação criada."
        );

        historicoRepository.save(historico);

        // Notificar o profissional sobre a nova solicitação.
        notificacaoService.criar(
                solicitacao.getProfissional().getUsuario(),
                solicitacao,
                TipoNotificacao.NOVA_SOLICITACAO,
                "Nova solicitação de serviço",
                cliente.getNome() + " enviou uma nova solicitação de serviço."
        );

        // 8. Retornar os dados da solicitação.
        return converter(solicitacao);
    }

    private String normalizarTexto(
            String valor,
            String mensagemObrigatorio,
            int tamanhoMaximo,
            String mensagemTamanho) {

        if (valor == null || valor.isBlank()) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    mensagemObrigatorio
            );
        }

        String resultado = valor.trim();

        if (resultado.length() > tamanhoMaximo) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    mensagemTamanho
            );
        }

        return resultado;
    }

    @Transactional(readOnly = true)
    public Page<SolicitacaoResponse> listarMinhas(
            java.util.UUID clienteId,
            Pageable pageable) {

        // 1. Buscar o cliente autenticado.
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
                    "Somente clientes podem consultar suas solicitações."
            );
        }

        // 2. Buscar solicitações pertencentes ao cliente.
        Page<SolicitacaoServico> solicitacoes =
                solicitacaoRepository.findByCliente_Id(
                        clienteId,
                        pageable
                );

        // 3. Converter para DTO.
        return solicitacoes.map(this::converter);
    }


@Transactional(readOnly = true)
public Page<SolicitacaoResponse> listarTodasParaAdmin(
        java.util.UUID administradorId,
        StatusSolicitacao status,
        Pageable pageable) {

Usuario administrador = usuarioRepository.findById(administradorId)
        .filter(usuario -> Boolean.TRUE.equals(usuario.getAtivo()))
        .orElseThrow(() -> new ResponseStatusException(
                HttpStatus.FORBIDDEN,
                "Administrador não encontrado ou inativo."
        ));

if (administrador.getTipo() != TipoUsuario.ADMIN) {
        throw new ResponseStatusException(
                HttpStatus.FORBIDDEN,
                "Acesso exclusivo para administradores."
        );
}

Page<SolicitacaoServico> solicitacoes;

if (status == null) {
        solicitacoes = solicitacaoRepository.findAll(pageable);
} else {
        solicitacoes = solicitacaoRepository.findByStatus(
                status,
                pageable
        );
}

return solicitacoes.map(this::converter);
}


    @Transactional
    public SolicitacaoResponse atualizarStatus(
            java.util.UUID profissionalUsuarioId,
            java.util.UUID solicitacaoId,
            br.com.conectaobra.dto.AtualizarStatusSolicitacaoRequest request) {

        // 1. Validar o usuário autenticado.
        Usuario profissionalUsuario = usuarioRepository
                .findById(profissionalUsuarioId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Usuário não encontrado."
                ));

        if (!Boolean.TRUE.equals(profissionalUsuario.getAtivo())) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "Sua conta está inativa."
            );
        }

        if (profissionalUsuario.getTipo() != TipoUsuario.PROFISSIONAL) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "Somente profissionais podem atualizar o andamento."
            );
        }

        // 2. Buscar a solicitação.
        SolicitacaoServico solicitacao = solicitacaoRepository
                .findById(solicitacaoId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Solicitação não encontrada."
                ));

        // 3. Verificar se pertence ao profissional autenticado.
        if (!solicitacao.getProfissional()
                .getUsuario().getId().equals(profissionalUsuarioId)) {

            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "Você não tem permissão para alterar esta solicitação."
            );
        }

        // 4. Validar a situação do perfil.
        if (solicitacao.getProfissional().getSituacao()
                != SituacaoProfissional.ATIVO) {

            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "Seu perfil profissional não está ativo."
            );
        }

        // 5. Obter os status.
        StatusSolicitacao statusAnterior = solicitacao.getStatus();
        StatusSolicitacao novoStatus = request.status();

        if (novoStatus == null) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Informe o novo status."
            );
        }

        // 6. Validar as transições permitidas.
        boolean transicaoPermitida = switch (statusAnterior) {

            case PENDENTE ->
                    novoStatus == StatusSolicitacao.ACEITA
                    || novoStatus == StatusSolicitacao.RECUSADA;

            case ACEITA ->
                    novoStatus == StatusSolicitacao.EM_NEGOCIACAO
                    || novoStatus == StatusSolicitacao.EM_EXECUCAO;

            case EM_NEGOCIACAO ->
                    novoStatus == StatusSolicitacao.EM_EXECUCAO;

            case EM_EXECUCAO ->
                    novoStatus == StatusSolicitacao.AGUARDANDO_CONFIRMACAO;

            default -> false;
        };

        if (!transicaoPermitida) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "Esta mudança de status não é permitida."
            );
        }

        // 7. Normalizar o motivo.
        String motivo = request.motivo();

        if (motivo != null) {
            motivo = motivo.trim();

            if (motivo.isBlank()) {
                motivo = null;
            }

            if (motivo != null && motivo.length() > 1000) {
                throw new ResponseStatusException(
                        HttpStatus.BAD_REQUEST,
                        "O motivo deve ter no máximo 1000 caracteres."
                );
            }
        }

        // 8. Atualizar a solicitação.
        solicitacao.atualizarStatus(novoStatus);
        solicitacaoRepository.saveAndFlush(solicitacao);

        // 9. Registrar a transição no histórico.
        HistoricoSolicitacao historico = new HistoricoSolicitacao(
                solicitacao,
                statusAnterior,
                novoStatus,
                profissionalUsuario,
                motivo
        );

        historicoRepository.save(historico);

        // Notificar o cliente sobre a atualização da solicitação.
        switch (novoStatus) {

        case ACEITA -> notificacaoService.criar(
                solicitacao.getCliente(),
                solicitacao,
                TipoNotificacao.SOLICITACAO_ACEITA,
                "Solicitação aceita",
                profissionalUsuario.getNome()
                        + " aceitou sua solicitação."
        );

        case RECUSADA -> notificacaoService.criar(
                solicitacao.getCliente(),
                solicitacao,
                TipoNotificacao.SOLICITACAO_RECUSADA,
                "Solicitação recusada",
                profissionalUsuario.getNome()
                        + " recusou sua solicitação."
        );

        case EM_NEGOCIACAO -> notificacaoService.criar(
                solicitacao.getCliente(),
                solicitacao,
                TipoNotificacao.NEGOCIACAO_INICIADA,
                "Negociação iniciada",
                profissionalUsuario.getNome()
                        + " iniciou a negociação do serviço."
        );

        case EM_EXECUCAO -> notificacaoService.criar(
                solicitacao.getCliente(),
                solicitacao,
                TipoNotificacao.EXECUCAO_INICIADA,
                "Serviço em execução",
                profissionalUsuario.getNome()
                        + " iniciou a execução do serviço."
        );

        case AGUARDANDO_CONFIRMACAO -> notificacaoService.criar(
                solicitacao.getCliente(),
                solicitacao,
                TipoNotificacao.SERVICO_FINALIZADO,
                "Serviço finalizado",
                profissionalUsuario.getNome()
                        + " informou que concluiu o serviço. "
                        + "Confirme a conclusão na solicitação."
        );

        default -> {
                // Nenhuma notificação para outros status.
        }
        }

        return converter(solicitacao);
    }

    @Transactional
    public SolicitacaoResponse confirmarConclusao(
            java.util.UUID clienteId,
            java.util.UUID solicitacaoId) {

        // 1. Buscar e validar o cliente autenticado.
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
                    "Somente clientes podem confirmar a conclusão."
            );
        }

        // 2. Buscar somente uma solicitação pertencente ao cliente.
        SolicitacaoServico solicitacao =
                solicitacaoRepository.findByIdAndCliente_Id(
                        solicitacaoId,
                        clienteId
                ).orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Solicitação não encontrada."
                ));

        // 3. A confirmação só pode ocorrer após o profissional
        // informar que terminou o serviço.
        if (solicitacao.getStatus()
                != StatusSolicitacao.AGUARDANDO_CONFIRMACAO) {

            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "Esta solicitação ainda não está aguardando confirmação."
            );
        }

        // 4. Registrar a mudança de status.
        StatusSolicitacao statusAnterior = solicitacao.getStatus();

        solicitacao.atualizarStatus(StatusSolicitacao.CONCLUIDA);

        solicitacaoRepository.saveAndFlush(solicitacao);

        // 5. Registrar a confirmação no histórico.
        HistoricoSolicitacao historico = new HistoricoSolicitacao(
                solicitacao,
                statusAnterior,
                StatusSolicitacao.CONCLUIDA,
                cliente,
                "Conclusão confirmada pelo cliente."
        );

        historicoRepository.save(historico);

        // Notificar o profissional sobre a confirmação do cliente.
        notificacaoService.criar(
                solicitacao.getProfissional().getUsuario(),
                solicitacao,
                TipoNotificacao.CONCLUSAO_CONFIRMADA,
                "Conclusão confirmada",
                cliente.getNome()
                        + " confirmou a conclusão do serviço."
        );

        // 6. Retornar a solicitação atualizada.
        return converter(solicitacao);
    }

    @Transactional(readOnly = true)
    public List<HistoricoSolicitacaoResponse> listarHistorico(
            java.util.UUID usuarioId,
            java.util.UUID solicitacaoId) {

        // 1. Buscar usuário autenticado.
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

        // 2. Buscar solicitação.
        SolicitacaoServico solicitacao = solicitacaoRepository
                .findById(solicitacaoId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Solicitação não encontrada."
                ));

        // 3. Verificar se é participante ou administrador.
        boolean administrador =
                usuario.getTipo() == TipoUsuario.ADMIN;

        boolean cliente =
                solicitacao.getCliente().getId().equals(usuarioId);

        boolean profissional =
                solicitacao.getProfissional()
                        .getUsuario()
                        .getId()
                        .equals(usuarioId);

        if (!administrador && !cliente && !profissional) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "Você não tem permissão para consultar este histórico."
            );
        }

        // 4. Buscar e converter o histórico.
        return historicoRepository
                .findBySolicitacao_IdOrderByCriadoEmAsc(solicitacaoId)
                .stream()
                .map(historico -> new HistoricoSolicitacaoResponse(
                        historico.getId(),
                        historico.getStatusAnterior(),
                        historico.getStatusNovo(),
                        historico.getAtor().getId(),
                        historico.getAtor().getNome(),
                        historico.getMotivo(),
                        historico.getCriadoEm()
                ))
                .toList();
    }

    @Transactional(readOnly = true)
        public Page<SolicitacaoResponse> listarRecebidas(
                java.util.UUID usuarioId,
                Pageable pageable) {

            // 1. Buscar o usuário autenticado.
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

            if (usuario.getTipo() != TipoUsuario.PROFISSIONAL) {
                throw new ResponseStatusException(
                        HttpStatus.FORBIDDEN,
                        "Somente profissionais podem consultar solicitações recebidas."
                );
            }

            // 2. Localizar o perfil profissional.
            PerfilProfissional perfil = perfilRepository
                    .findByUsuario_Id(usuarioId)
                    .orElseThrow(() -> new ResponseStatusException(
                            HttpStatus.NOT_FOUND,
                            "Perfil profissional não encontrado."
                    ));

            if (perfil.getSituacao() != SituacaoProfissional.ATIVO) {
                throw new ResponseStatusException(
                        HttpStatus.FORBIDDEN,
                        "Seu perfil profissional não está ativo."
                );
            }

            // 3. Buscar solicitações destinadas ao profissional.
            Page<SolicitacaoServico> solicitacoes =
                    solicitacaoRepository.findByProfissional_Id(
                            perfil.getId(),
                            pageable
                    );

            // 4. Converter para DTO.
            return solicitacoes.map(this::converter);
        }
    
    @Transactional(readOnly = true)
    public SolicitacaoResponse obterDetalhe(
            java.util.UUID usuarioId,
            java.util.UUID solicitacaoId) {

        // 1. Buscar usuário autenticado.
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

        // 2. Buscar solicitação.
        SolicitacaoServico solicitacao = solicitacaoRepository
                .findById(solicitacaoId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Solicitação não encontrada."
                ));

        // 3. Verificar participação ou administração.
        boolean administrador =
                usuario.getTipo() == TipoUsuario.ADMIN;

        boolean cliente =
                solicitacao.getCliente().getId().equals(usuarioId);

        boolean profissional =
                solicitacao.getProfissional()
                        .getUsuario()
                        .getId()
                        .equals(usuarioId);

        if (!administrador && !cliente && !profissional) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "Você não tem permissão para consultar esta solicitação."
            );
        }

        // 4. Retornar os detalhes.
        return converter(solicitacao);
    }

    @Transactional
    public AnexoSolicitacaoResponse anexar(
            java.util.UUID clienteId,
            java.util.UUID solicitacaoId,
            MultipartFile arquivo) {

        // 1. Validar o cliente.
        Usuario cliente = usuarioRepository.findById(clienteId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Cliente não encontrado."
                ));

        if (!Boolean.TRUE.equals(cliente.getAtivo())
                || cliente.getTipo() != TipoUsuario.CLIENTE) {

            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "Somente clientes ativos podem enviar anexos."
            );
        }

        // 2. Verificar se a solicitação pertence ao cliente.
        SolicitacaoServico solicitacao =
                solicitacaoRepository.findByIdAndCliente_Id(
                        solicitacaoId,
                        clienteId
                ).orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Solicitação não encontrada."
                ));

        // 3. Armazenar o arquivo fisicamente.
        AnexoSolicitacaoStorageService.ArquivoArmazenado armazenado =
                anexoStorage.salvar(arquivo);

        try {

            // 4. Registrar o anexo no banco.
            AnexoSolicitacao anexo = new AnexoSolicitacao(
                    solicitacao,
                    armazenado.nomeArquivo(),
                    armazenado.tipoMime(),
                    cliente
            );

            anexo = anexoRepository.save(anexo);

            // 5. Remover o arquivo caso a transação seja revertida.
            String nomeArquivo = armazenado.nomeArquivo();

            TransactionSynchronizationManager.registerSynchronization(
                    new TransactionSynchronization() {

                        @Override
                        public void afterCompletion(int status) {

                            if (status != STATUS_COMMITTED) {
                                anexoStorage.excluir(nomeArquivo);
                            }
                        }
                    }
            );

            return converterAnexo(anexo);

        } catch (RuntimeException e) {

            anexoStorage.excluir(armazenado.nomeArquivo());

            throw e;
        }
    }

    @Transactional(readOnly = true)
    public List<AnexoSolicitacaoResponse> listarAnexos(
            java.util.UUID usuarioId,
            java.util.UUID solicitacaoId) {

        Usuario usuario = usuarioRepository.findById(usuarioId)
                .filter(u -> Boolean.TRUE.equals(u.getAtivo()))
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Usuário não encontrado."
                ));

        SolicitacaoServico solicitacao = solicitacaoRepository
                .findById(solicitacaoId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Solicitação não encontrada."
                ));

        boolean administrador =
                usuario.getTipo() == TipoUsuario.ADMIN;

        boolean cliente =
                solicitacao.getCliente().getId().equals(usuarioId);

        boolean profissional =
                solicitacao.getProfissional()
                        .getUsuario()
                        .getId()
                        .equals(usuarioId);

        if (!administrador && !cliente && !profissional) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "Você não tem permissão para consultar estes anexos."
            );
        }

        return anexoRepository
                .findBySolicitacao_IdOrderByCriadoEmAsc(solicitacaoId)
                .stream()
                .map(this::converterAnexo)
                .toList();
    }
    private SolicitacaoResponse converter(
            SolicitacaoServico solicitacao) {

        return new SolicitacaoResponse(
                solicitacao.getId(),

                solicitacao.getCliente().getId(),
                solicitacao.getCliente().getNome(),

                solicitacao.getProfissional().getId(),
                solicitacao.getProfissional().getUsuario().getNome(),

                solicitacao.getCategoria().getId(),
                solicitacao.getCategoria().getNome(),

                solicitacao.getDescricao(),
                solicitacao.getLocalServico(),

                solicitacao.getStatus(),

                solicitacao.getCriadaEm(),
                solicitacao.getAtualizadaEm()
        );
    }

    private AnexoSolicitacaoResponse converterAnexo(
            AnexoSolicitacao anexo) {

        return new AnexoSolicitacaoResponse(
                anexo.getId(),
                anexo.getTipoMime(),
                anexo.getEnviadoPor().getId(),
                anexo.getEnviadoPor().getNome(),
                anexo.getCriadoEm(),
                "/api/solicitacoes/"
                        + anexo.getSolicitacao().getId()
                        + "/anexos/"
                        + anexo.getId()
                        + "/arquivo"
        );
    }

    @Transactional(readOnly = true)
    public ArquivoAnexo obterArquivo(
            java.util.UUID usuarioId,
            java.util.UUID solicitacaoId,
            java.util.UUID anexoId) {

        // 1. Validar usuário autenticado.
        Usuario usuario = usuarioRepository.findById(usuarioId)
                .filter(u -> Boolean.TRUE.equals(u.getAtivo()))
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Usuário não encontrado."
                ));

        // 2. Buscar solicitação.
        SolicitacaoServico solicitacao = solicitacaoRepository
                .findById(solicitacaoId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Solicitação não encontrada."
                ));

        // 3. Verificar se o usuário participa da solicitação.
        boolean administrador =
                usuario.getTipo() == TipoUsuario.ADMIN;

        boolean cliente =
                solicitacao.getCliente().getId().equals(usuarioId);

        boolean profissional =
                solicitacao.getProfissional()
                        .getUsuario().getId().equals(usuarioId);

        if (!administrador && !cliente && !profissional) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "Você não tem permissão para visualizar este arquivo."
            );
        }

        // 4. Buscar anexo pertencente à solicitação.
        AnexoSolicitacao anexo = anexoRepository
                .findByIdAndSolicitacao_Id(anexoId, solicitacaoId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Anexo não encontrado."
                ));

        // 5. Ler arquivo privado.
        byte[] conteudo = anexoStorage.ler(anexo.getArquivoUrl());

        return new ArquivoAnexo(
                conteudo,
                anexo.getTipoMime(),
                anexo.getArquivoUrl()
        );
    }

    public record ArquivoAnexo(
        byte[] conteudo,
        String tipoMime,
        String nomeArquivo
    ) {
    }

    @Transactional
        public SolicitacaoResponse cancelar(
                java.util.UUID usuarioId,
                java.util.UUID solicitacaoId,
                CancelarSolicitacaoRequest request) {

        // 1. Identificar o usuário autenticado.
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

        // 2. Buscar a solicitação.
        SolicitacaoServico solicitacao = solicitacaoRepository
                .findById(solicitacaoId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Solicitação não encontrada."
                ));

        // 3. Verificar se o usuário é um dos participantes.
        boolean cliente =
                usuario.getTipo() == TipoUsuario.CLIENTE
                && solicitacao.getCliente().getId().equals(usuarioId);

        boolean profissional =
                usuario.getTipo() == TipoUsuario.PROFISSIONAL
                && solicitacao.getProfissional()
                        .getUsuario().getId().equals(usuarioId);

        if (!cliente && !profissional) {
                throw new ResponseStatusException(
                        HttpStatus.FORBIDDEN,
                        "Você não tem permissão para cancelar esta solicitação."
                );
        }

        // 4. Validar as situações permitidas.
        StatusSolicitacao statusAtual = solicitacao.getStatus();

        boolean clientePodeCancelar =
                cliente && (
                        statusAtual == StatusSolicitacao.PENDENTE
                        || statusAtual == StatusSolicitacao.ACEITA
                        || statusAtual == StatusSolicitacao.EM_NEGOCIACAO
                );

        boolean profissionalPodeCancelar =
                profissional && (
                        statusAtual == StatusSolicitacao.ACEITA
                        || statusAtual == StatusSolicitacao.EM_NEGOCIACAO
                );

        if (!clientePodeCancelar && !profissionalPodeCancelar) {
                throw new ResponseStatusException(
                        HttpStatus.CONFLICT,
                        "O cancelamento não é permitido nesta situação."
                );
        }

        // 5. Validar o motivo.
        String motivo = request.motivo().trim();

        if (motivo.isBlank() || motivo.length() > 1000) {
                throw new ResponseStatusException(
                        HttpStatus.BAD_REQUEST,
                        "Informe um motivo válido com até 1000 caracteres."
                );
        }

        // 6. Registrar o cancelamento.
        StatusSolicitacao statusAnterior = solicitacao.getStatus();

        solicitacao.registrarCancelamento(usuario, motivo);

        solicitacaoRepository.saveAndFlush(solicitacao);

        // 7. Registrar a mudança no histórico.
        HistoricoSolicitacao historico = new HistoricoSolicitacao(
                solicitacao,
                statusAnterior,
                StatusSolicitacao.CANCELADA,
                usuario,
                motivo
        );

        historicoRepository.save(historico);

        // Identificar quem deverá receber a notificação.
        Usuario destinatario = cliente
                ? solicitacao.getProfissional().getUsuario()
                : solicitacao.getCliente();

        // Notificar a outra parte sobre o cancelamento.
        notificacaoService.criar(
                destinatario,
                solicitacao,
                TipoNotificacao.SOLICITACAO_CANCELADA,
                "Solicitação cancelada",
                usuario.getNome() + " cancelou a solicitação de serviço."
        );

        return converter(solicitacao);
        }
    
}