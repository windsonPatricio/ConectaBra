
package br.com.conectaobra.service;

import br.com.conectaobra.domain.entity.*;
import br.com.conectaobra.domain.enums.*;
import br.com.conectaobra.dto.AtualizarStatusSolicitacaoRequest;
import br.com.conectaobra.dto.CancelarSolicitacaoRequest;
import br.com.conectaobra.exception.*;
import br.com.conectaobra.dto.CriarSolicitacaoRequest;
import br.com.conectaobra.repository.*;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;

import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import org.springframework.http.HttpStatus;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.web.server.ResponseStatusException;

import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;
import java.util.List;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;

@ExtendWith(MockitoExtension.class)
class SolicitacaoServicoServiceTest {

    @Mock
    private UsuarioRepository usuarioRepository;

    @Mock
    private PerfilProfissionalRepository perfilRepository;

    @Mock
    private CategoriaServicoRepository categoriaRepository;

    @Mock
    private ProfissionalCategoriaRepository associacaoRepository;

    @Mock
    private SolicitacaoServicoRepository solicitacaoRepository;

    @Mock
    private HistoricoSolicitacaoRepository historicoRepository;

    @Mock
    private AnexoSolicitacaoRepository anexoRepository;

    @Mock
    private AnexoSolicitacaoStorageService anexoStorage;

    @Mock
    private NotificacaoService notificacaoService;

    @InjectMocks
    private SolicitacaoServicoService service;

    private UUID clienteId;
    private UUID profissionalId;
    private UUID outroProfissionalId;
    private UUID solicitacaoId;
    private UUID categoriaId;

    private Usuario cliente;
    private Usuario profissionalUsuario;
    private Usuario outroProfissionalUsuario;
    private PerfilProfissional perfil;
    private CategoriaServico categoria;
    private SolicitacaoServico solicitacao;

    @BeforeEach
    void configurar() {

        clienteId = UUID.randomUUID();
        profissionalId = UUID.randomUUID();
        outroProfissionalId = UUID.randomUUID();
        solicitacaoId = UUID.randomUUID();
        categoriaId = UUID.randomUUID();

        cliente = criarUsuario(
                clienteId,
                "Cliente Teste",
                "cliente@exemplo.com",
                TipoUsuario.CLIENTE
        );

        profissionalUsuario = criarUsuario(
                profissionalId,
                "Profissional Teste",
                "profissional@exemplo.com",
                TipoUsuario.PROFISSIONAL
        );

        outroProfissionalUsuario = criarUsuario(
                outroProfissionalId,
                "Outro Profissional",
                "outro@exemplo.com",
                TipoUsuario.PROFISSIONAL
        );

        perfil = new PerfilProfissional(profissionalUsuario);

        ReflectionTestUtils.setField(
                perfil,
                "id",
                UUID.randomUUID()
        );

        perfil.setSituacao(SituacaoProfissional.ATIVO);

        categoria = mock(CategoriaServico.class);

        solicitacao = new SolicitacaoServico(
                cliente,
                perfil,
                categoria,
                "Reforma de banheiro",
                "Nova Cruz/RN"
        );

        ReflectionTestUtils.setField(
                solicitacao,
                "id",
                solicitacaoId
        );
    }

    private Usuario criarUsuario(
            UUID id,
            String nome,
            String email,
            TipoUsuario tipo
    ) {
        Usuario usuario = new Usuario(
                nome,
                email,
                "84999999999",
                "hash-da-senha",
                tipo
        );

        ReflectionTestUtils.setField(
                usuario,
                "id",
                id
        );

        return usuario;
    }

    private void prepararBuscaDoProfissional() {
        when(usuarioRepository.findById(profissionalId))
                .thenReturn(Optional.of(profissionalUsuario));

        when(solicitacaoRepository.findById(solicitacaoId))
                .thenReturn(Optional.of(solicitacao));
    }

    private void prepararBuscaDoCliente() {
        when(usuarioRepository.findById(clienteId))
                .thenReturn(Optional.of(cliente));

        when(solicitacaoRepository
                .findByIdAndCliente_Id(solicitacaoId, clienteId))
                .thenReturn(Optional.of(solicitacao));
    }

    private void configurarCategoriaParaResposta() {
        when(categoria.getId()).thenReturn(categoriaId);
        when(categoria.getNome()).thenReturn("Construção");
    }

    @Test
    void devePermitirProfissionalAceitarSolicitacaoPendente() {

        prepararBuscaDoProfissional();

        AtualizarStatusSolicitacaoRequest request =
                new AtualizarStatusSolicitacaoRequest(
                        StatusSolicitacao.ACEITA,
                        "Solicitação aceita."
                );
        
        configurarCategoriaParaResposta();

        var resposta = service.atualizarStatus(
                profissionalId,
                solicitacaoId,
                request
        );

        assertEquals(
                StatusSolicitacao.ACEITA,
                solicitacao.getStatus()
        );

        assertEquals(
                StatusSolicitacao.ACEITA,
                resposta.status()
        );

        verify(solicitacaoRepository)
                .saveAndFlush(solicitacao);

        verify(historicoRepository)
                .save(any(HistoricoSolicitacao.class));

        verify(notificacaoService).criar(
                eq(cliente),
                eq(solicitacao),
                eq(TipoNotificacao.SOLICITACAO_ACEITA),
                any(String.class),
                any(String.class)
        );
    }

    @Test
    void naoDevePermitirTransicaoDeStatusInvalida() {

        prepararBuscaDoProfissional();

        // PENDENTE não pode avançar diretamente para EM_EXECUCAO.
        AtualizarStatusSolicitacaoRequest request =
                new AtualizarStatusSolicitacaoRequest(
                        StatusSolicitacao.EM_EXECUCAO,
                        null
                );

        ResponseStatusException excecao = assertThrows(
                ResponseStatusException.class,
                () -> service.atualizarStatus(
                        profissionalId,
                        solicitacaoId,
                        request
                )
        );

        assertEquals(
                HttpStatus.CONFLICT.value(),
                excecao.getStatusCode().value()
        );

        assertEquals(
                StatusSolicitacao.PENDENTE,
                solicitacao.getStatus()
        );

        verify(solicitacaoRepository, never())
                .saveAndFlush(any());

        verifyNoInteractions(historicoRepository);
        verifyNoInteractions(notificacaoService);
    }

    @Test
    void naoDevePermitirAtualizacaoPorOutroProfissional() {

        when(usuarioRepository.findById(outroProfissionalId))
                .thenReturn(Optional.of(outroProfissionalUsuario));

        when(solicitacaoRepository.findById(solicitacaoId))
                .thenReturn(Optional.of(solicitacao));

        AtualizarStatusSolicitacaoRequest request =
                new AtualizarStatusSolicitacaoRequest(
                        StatusSolicitacao.ACEITA,
                        null
                );

        ResponseStatusException excecao = assertThrows(
                ResponseStatusException.class,
                () -> service.atualizarStatus(
                        outroProfissionalId,
                        solicitacaoId,
                        request
                )
        );

        assertEquals(
                HttpStatus.FORBIDDEN.value(),
                excecao.getStatusCode().value()
        );

        assertEquals(
                StatusSolicitacao.PENDENTE,
                solicitacao.getStatus()
        );

        verify(solicitacaoRepository, never())
                .saveAndFlush(any());

        verifyNoInteractions(historicoRepository);
        verifyNoInteractions(notificacaoService);
    }

    @Test
    void devePermitirClienteConfirmarConclusao() {

        prepararBuscaDoCliente();

        solicitacao.atualizarStatus(
                StatusSolicitacao.AGUARDANDO_CONFIRMACAO
        );

        configurarCategoriaParaResposta();

        var resposta = service.confirmarConclusao(
                clienteId,
                solicitacaoId
        );

        assertEquals(
                StatusSolicitacao.CONCLUIDA,
                solicitacao.getStatus()
        );

        assertEquals(
                StatusSolicitacao.CONCLUIDA,
                resposta.status()
        );

        verify(solicitacaoRepository)
                .saveAndFlush(solicitacao);

        verify(historicoRepository)
                .save(any(HistoricoSolicitacao.class));

        verify(notificacaoService).criar(
                eq(profissionalUsuario),
                eq(solicitacao),
                eq(TipoNotificacao.CONCLUSAO_CONFIRMADA),
                any(String.class),
                any(String.class)
        );
    }

    @Test
    void naoDevePermitirConfirmacaoAntesDoProfissionalFinalizar() {

        prepararBuscaDoCliente();

        solicitacao.atualizarStatus(
                StatusSolicitacao.EM_EXECUCAO
        );

        ResponseStatusException excecao = assertThrows(
                ResponseStatusException.class,
                () -> service.confirmarConclusao(
                        clienteId,
                        solicitacaoId
                )
        );

        assertEquals(
                HttpStatus.CONFLICT.value(),
                excecao.getStatusCode().value()
        );

        assertEquals(
                StatusSolicitacao.EM_EXECUCAO,
                solicitacao.getStatus()
        );

        verify(solicitacaoRepository, never())
                .saveAndFlush(any());

        verifyNoInteractions(historicoRepository);
        verifyNoInteractions(notificacaoService);
    }

    @Test
    void devePermitirClienteCancelarSolicitacaoPendente() {

        when(usuarioRepository.findById(clienteId))
                .thenReturn(Optional.of(cliente));

        when(solicitacaoRepository.findById(solicitacaoId))
                .thenReturn(Optional.of(solicitacao));

        CancelarSolicitacaoRequest request =
                new CancelarSolicitacaoRequest(
                        "  Cliente desistiu do serviço.  "
                );
                
        configurarCategoriaParaResposta();

        var resposta = service.cancelar(
                clienteId,
                solicitacaoId,
                request
        );

        assertEquals(
                StatusSolicitacao.CANCELADA,
                solicitacao.getStatus()
        );

        assertEquals(
                "Cliente desistiu do serviço.",
                solicitacao.getMotivoCancelamento()
        );

        assertEquals(
                cliente,
                solicitacao.getCanceladaPor()
        );

        assertEquals(
                StatusSolicitacao.CANCELADA,
                resposta.status()
        );

        verify(solicitacaoRepository)
                .saveAndFlush(solicitacao);

        verify(historicoRepository)
                .save(any(HistoricoSolicitacao.class));

        verify(notificacaoService).criar(
                eq(profissionalUsuario),
                eq(solicitacao),
                eq(TipoNotificacao.SOLICITACAO_CANCELADA),
                any(String.class),
                any(String.class)
        );
    }

    @Test
    void naoDevePermitirCancelamentoDuranteExecucao() {

        when(usuarioRepository.findById(clienteId))
                .thenReturn(Optional.of(cliente));

        when(solicitacaoRepository.findById(solicitacaoId))
                .thenReturn(Optional.of(solicitacao));

        solicitacao.atualizarStatus(
                StatusSolicitacao.EM_EXECUCAO
        );

        CancelarSolicitacaoRequest request =
                new CancelarSolicitacaoRequest(
                        "Não desejo continuar."
                );

        ResponseStatusException excecao = assertThrows(
                ResponseStatusException.class,
                () -> service.cancelar(
                        clienteId,
                        solicitacaoId,
                        request
                )
        );

        assertEquals(
                HttpStatus.CONFLICT.value(),
                excecao.getStatusCode().value()
        );

        assertEquals(
                StatusSolicitacao.EM_EXECUCAO,
                solicitacao.getStatus()
        );

        verify(solicitacaoRepository, never())
                .saveAndFlush(any());

        verifyNoInteractions(historicoRepository);
        verifyNoInteractions(notificacaoService);
    }


    @Test
    void deveCriarSolicitacaoComSucesso() {

        when(usuarioRepository.findById(clienteId))
                .thenReturn(Optional.of(cliente));

        when(perfilRepository.findById(perfil.getId()))
                .thenReturn(Optional.of(perfil));

        when(categoriaRepository.findById(categoriaId))
                .thenReturn(Optional.of(categoria));

        when(categoria.getAtiva()).thenReturn(true);
        when(categoria.getId()).thenReturn(categoriaId);
        when(categoria.getNome()).thenReturn("Construção");

        when(associacaoRepository
                .existsByProfissional_IdAndCategoria_Id(
                        perfil.getId(),
                        categoriaId
                ))
                .thenReturn(true);

        when(solicitacaoRepository.save(any(SolicitacaoServico.class)))
                .thenAnswer(invocacao -> {
                    SolicitacaoServico salva = invocacao.getArgument(0);

                    ReflectionTestUtils.setField(
                            salva,
                            "id",
                            UUID.randomUUID()
                    );

                    return salva;
                });

        CriarSolicitacaoRequest request =
                new CriarSolicitacaoRequest(
                        perfil.getId(),
                        categoriaId,
                        "  Reforma de banheiro  ",
                        "  Nova Cruz/RN  "
                );

        var resposta = service.criar(clienteId, request);

        assertNotNull(resposta);
        assertEquals(StatusSolicitacao.PENDENTE, resposta.status());
        assertEquals("Reforma de banheiro", resposta.descricao());
        assertEquals("Nova Cruz/RN", resposta.localServico());
        assertEquals(clienteId, resposta.clienteId());
        assertEquals(perfil.getId(), resposta.profissionalId());
        assertEquals(categoriaId, resposta.categoriaId());

        verify(solicitacaoRepository)
                .save(any(SolicitacaoServico.class));

        verify(historicoRepository)
                .save(any(HistoricoSolicitacao.class));

        verify(notificacaoService).criar(
                eq(profissionalUsuario),
                any(SolicitacaoServico.class),
                eq(TipoNotificacao.NOVA_SOLICITACAO),
                eq("Nova solicitação de serviço"),
                anyString()
        );
    }

    @Test
    void naoDeveCriarSolicitacaoParaClienteInativo() {

        cliente.setAtivo(false);

        when(usuarioRepository.findById(clienteId))
                .thenReturn(Optional.of(cliente));

        CriarSolicitacaoRequest request =
                new CriarSolicitacaoRequest(
                        perfil.getId(),
                        categoriaId,
                        "Reforma de banheiro",
                        "Nova Cruz/RN"
                );

        ResponseStatusException excecao = assertThrows(
                ResponseStatusException.class,
                () -> service.criar(clienteId, request)
        );

        assertEquals(
                HttpStatus.FORBIDDEN.value(),
                excecao.getStatusCode().value()
        );

        verifyNoInteractions(
                perfilRepository,
                categoriaRepository,
                associacaoRepository,
                solicitacaoRepository,
                historicoRepository,
                notificacaoService
        );
    }

    @Test
    void naoDeveCriarSolicitacaoParaProfissionalPendente() {

        perfil.setSituacao(SituacaoProfissional.PENDENTE);

        when(usuarioRepository.findById(clienteId))
                .thenReturn(Optional.of(cliente));

        when(perfilRepository.findById(perfil.getId()))
                .thenReturn(Optional.of(perfil));

        CriarSolicitacaoRequest request =
                new CriarSolicitacaoRequest(
                        perfil.getId(),
                        categoriaId,
                        "Reforma de banheiro",
                        "Nova Cruz/RN"
                );

        ResponseStatusException excecao = assertThrows(
                ResponseStatusException.class,
                () -> service.criar(clienteId, request)
        );

        assertEquals(
                HttpStatus.CONFLICT.value(),
                excecao.getStatusCode().value()
        );

        verifyNoInteractions(
                categoriaRepository,
                associacaoRepository,
                solicitacaoRepository,
                historicoRepository,
                notificacaoService
        );
    }

    @Test
    void naoDeveCriarSolicitacaoComCategoriaInativa() {

        when(usuarioRepository.findById(clienteId))
                .thenReturn(Optional.of(cliente));

        when(perfilRepository.findById(perfil.getId()))
                .thenReturn(Optional.of(perfil));

        when(categoriaRepository.findById(categoriaId))
                .thenReturn(Optional.of(categoria));

        when(categoria.getAtiva()).thenReturn(false);

        CriarSolicitacaoRequest request =
                new CriarSolicitacaoRequest(
                        perfil.getId(),
                        categoriaId,
                        "Reforma de banheiro",
                        "Nova Cruz/RN"
                );

        ResponseStatusException excecao = assertThrows(
                ResponseStatusException.class,
                () -> service.criar(clienteId, request)
        );

        assertEquals(
                HttpStatus.CONFLICT.value(),
                excecao.getStatusCode().value()
        );

        verifyNoInteractions(
                associacaoRepository,
                solicitacaoRepository,
                historicoRepository,
                notificacaoService
        );
    }

    @Test
    void naoDeveCriarSolicitacaoParaCategoriaNaoOferecida() {

        when(usuarioRepository.findById(clienteId))
                .thenReturn(Optional.of(cliente));

        when(perfilRepository.findById(perfil.getId()))
                .thenReturn(Optional.of(perfil));

        when(categoriaRepository.findById(categoriaId))
        .thenReturn(Optional.of(categoria));

        when(categoria.getAtiva()).thenReturn(true);
        when(categoria.getId()).thenReturn(categoriaId);

        when(associacaoRepository
                .existsByProfissional_IdAndCategoria_Id(
                        perfil.getId(),
                        categoriaId
                ))
                .thenReturn(false);

        CriarSolicitacaoRequest request =
                new CriarSolicitacaoRequest(
                        perfil.getId(),
                        categoriaId,
                        "Reforma de banheiro",
                        "Nova Cruz/RN"
                );

        ResponseStatusException excecao = assertThrows(
                ResponseStatusException.class,
                () -> service.criar(clienteId, request)
        );

        assertEquals(
                HttpStatus.BAD_REQUEST.value(),
                excecao.getStatusCode().value()
        );

        verify(solicitacaoRepository, never())
                .save(any(SolicitacaoServico.class));

        verifyNoInteractions(
                historicoRepository,
                notificacaoService
        );
    }


    @Test
    void deveListarSolicitacoesDoClienteAutenticado() {

        Pageable pageable = PageRequest.of(0, 10);

        when(usuarioRepository.findById(clienteId))
                .thenReturn(Optional.of(cliente));

        when(solicitacaoRepository.findByCliente_Id(
                clienteId,
                pageable
        )).thenReturn(new PageImpl<>(List.of(solicitacao)));

        configurarCategoriaParaResposta();

        var resultado = service.listarMinhas(clienteId, pageable);

        assertEquals(1, resultado.getTotalElements());
        assertEquals(
                solicitacaoId,
                resultado.getContent().get(0).id()
        );

        verify(solicitacaoRepository)
                .findByCliente_Id(clienteId, pageable);
    }

    @Test
    void naoDevePermitirProfissionalListarComoCliente() {

        Pageable pageable = PageRequest.of(0, 10);

        when(usuarioRepository.findById(profissionalId))
                .thenReturn(Optional.of(profissionalUsuario));

        ResponseStatusException excecao = assertThrows(
                ResponseStatusException.class,
                () -> service.listarMinhas(profissionalId, pageable)
        );

        assertEquals(
                HttpStatus.FORBIDDEN.value(),
                excecao.getStatusCode().value()
        );

        verify(solicitacaoRepository, never())
                .findByCliente_Id(any(), any());
    }

    @Test
    void deveListarSolicitacoesRecebidasPorProfissionalAtivo() {

        Pageable pageable = PageRequest.of(0, 10);

        when(usuarioRepository.findById(profissionalId))
                .thenReturn(Optional.of(profissionalUsuario));

        when(perfilRepository.findByUsuario_Id(profissionalId))
                .thenReturn(Optional.of(perfil));

        when(solicitacaoRepository.findByProfissional_Id(
                perfil.getId(),
                pageable
        )).thenReturn(new PageImpl<>(List.of(solicitacao)));

        configurarCategoriaParaResposta();

        var resultado = service.listarRecebidas(
                profissionalId,
                pageable
        );

        assertEquals(1, resultado.getTotalElements());
        assertEquals(
                solicitacaoId,
                resultado.getContent().get(0).id()
        );

        verify(solicitacaoRepository)
                .findByProfissional_Id(perfil.getId(), pageable);
    }

    @Test
    void naoDeveListarSolicitacoesParaPerfilProfissionalPendente() {

        Pageable pageable = PageRequest.of(0, 10);

        perfil.setSituacao(SituacaoProfissional.PENDENTE);

        when(usuarioRepository.findById(profissionalId))
                .thenReturn(Optional.of(profissionalUsuario));

        when(perfilRepository.findByUsuario_Id(profissionalId))
                .thenReturn(Optional.of(perfil));

        ResponseStatusException excecao = assertThrows(
                ResponseStatusException.class,
                () -> service.listarRecebidas(
                        profissionalId,
                        pageable
                )
        );

        assertEquals(
                HttpStatus.FORBIDDEN.value(),
                excecao.getStatusCode().value()
        );

        verify(solicitacaoRepository, never())
                .findByProfissional_Id(any(), any());
    }

    @Test
    void naoDevePermitirTerceiroConsultarDetalhes() {

        when(usuarioRepository.findById(outroProfissionalId))
                .thenReturn(Optional.of(outroProfissionalUsuario));

        when(solicitacaoRepository.findById(solicitacaoId))
                .thenReturn(Optional.of(solicitacao));

        ResponseStatusException excecao = assertThrows(
                ResponseStatusException.class,
                () -> service.obterDetalhe(
                        outroProfissionalId,
                        solicitacaoId
                )
        );

        assertEquals(
                HttpStatus.FORBIDDEN.value(),
                excecao.getStatusCode().value()
        );

        verifyNoInteractions(categoriaRepository);
    }

    @Test
    void naoDevePermitirTerceiroConsultarHistorico() {

        when(usuarioRepository.findById(outroProfissionalId))
                .thenReturn(Optional.of(outroProfissionalUsuario));

        when(solicitacaoRepository.findById(solicitacaoId))
                .thenReturn(Optional.of(solicitacao));

        ResponseStatusException excecao = assertThrows(
                ResponseStatusException.class,
                () -> service.listarHistorico(
                        outroProfissionalId,
                        solicitacaoId
                )
        );

        assertEquals(
                HttpStatus.FORBIDDEN.value(),
                excecao.getStatusCode().value()
        );

        verifyNoInteractions(historicoRepository);
    }

    @Test
    void devePermitirAdministradorConsultarHistorico() {

        UUID administradorId = UUID.randomUUID();

        Usuario administrador = criarUsuario(
                administradorId,
                "Administrador",
                "admin@exemplo.com",
                TipoUsuario.ADMIN
        );

        when(usuarioRepository.findById(administradorId))
                .thenReturn(Optional.of(administrador));

        when(solicitacaoRepository.findById(solicitacaoId))
                .thenReturn(Optional.of(solicitacao));

        when(historicoRepository
                .findBySolicitacao_IdOrderByCriadoEmAsc(solicitacaoId))
                .thenReturn(List.of());

        var resultado = service.listarHistorico(
                administradorId,
                solicitacaoId
        );

        assertNotNull(resultado);
        assertTrue(resultado.isEmpty());

        verify(historicoRepository)
                .findBySolicitacao_IdOrderByCriadoEmAsc(solicitacaoId);
    }


    private void prepararEnvioAnexo(
            MockMultipartFile arquivo,
            String nomeArquivo,
            UUID anexoId
    ) {

        when(usuarioRepository.findById(clienteId))
                .thenReturn(Optional.of(cliente));

        when(solicitacaoRepository.findByIdAndCliente_Id(
                solicitacaoId,
                clienteId
        )).thenReturn(Optional.of(solicitacao));

        when(anexoStorage.salvar(arquivo))
                .thenReturn(
                        new AnexoSolicitacaoStorageService.ArquivoArmazenado(
                                nomeArquivo,
                                "image/jpeg"
                        )
                );

        when(anexoRepository.save(any(AnexoSolicitacao.class)))
                .thenAnswer(invocacao -> {
                    AnexoSolicitacao anexo = invocacao.getArgument(0);

                    ReflectionTestUtils.setField(
                            anexo,
                            "id",
                            anexoId
                    );

                    ReflectionTestUtils.setField(
                            anexo,
                            "criadoEm",
                            java.time.OffsetDateTime.now(
                                    java.time.ZoneOffset.UTC
                            )
                    );

                    return anexo;
                });
    }

    @Test
    void deveAnexarArquivoComSucesso() {

        UUID anexoId = UUID.randomUUID();
        String nomeArquivo = "foto-salva.jpg";

        MockMultipartFile arquivo = new MockMultipartFile(
                "arquivo",
                "foto.jpg",
                "image/jpeg",
                new byte[]{1, 2, 3}
        );

        prepararEnvioAnexo(arquivo, nomeArquivo, anexoId);

        TransactionSynchronizationManager.initSynchronization();

        try {
            var resposta = service.anexar(
                    clienteId,
                    solicitacaoId,
                    arquivo
            );

            assertNotNull(resposta);
            assertEquals(anexoId, resposta.id());
            assertEquals("image/jpeg", resposta.tipoMime());
            assertEquals(clienteId, resposta.enviadoPorId());

            assertEquals(
                    "/api/solicitacoes/" + solicitacaoId
                            + "/anexos/" + anexoId + "/arquivo",
                    resposta.urlDownload()
            );

            var sincronizacoes =
                    TransactionSynchronizationManager.getSynchronizations();

            assertFalse(sincronizacoes.isEmpty());

            sincronizacoes.forEach(s ->
                    s.afterCompletion(
                            TransactionSynchronization.STATUS_COMMITTED
                    )
            );

            verify(anexoRepository).save(
                    any(AnexoSolicitacao.class)
            );

            verify(anexoStorage, never()).excluir(anyString());

        } finally {
            if (TransactionSynchronizationManager.isSynchronizationActive()) {
                TransactionSynchronizationManager.clearSynchronization();
            }
        }
    }

    @Test
    void deveExcluirArquivoQuandoTransacaoForRevertida() {

        UUID anexoId = UUID.randomUUID();
        String nomeArquivo = "foto-rollback.jpg";

        MockMultipartFile arquivo = new MockMultipartFile(
                "arquivo",
                "foto.jpg",
                "image/jpeg",
                new byte[]{1, 2, 3}
        );

        prepararEnvioAnexo(arquivo, nomeArquivo, anexoId);

        TransactionSynchronizationManager.initSynchronization();

        try {
            service.anexar(
                    clienteId,
                    solicitacaoId,
                    arquivo
            );

            var sincronizacoes =
                    TransactionSynchronizationManager.getSynchronizations();

            sincronizacoes.forEach(s ->
                    s.afterCompletion(
                            TransactionSynchronization.STATUS_ROLLED_BACK
                    )
            );

            verify(anexoStorage).excluir(nomeArquivo);

        } finally {
            if (TransactionSynchronizationManager.isSynchronizationActive()) {
                TransactionSynchronizationManager.clearSynchronization();
            }
        }
    }

    @Test
    void deveExcluirArquivoQuandoSalvamentoNoBancoFalhar() {

        String nomeArquivo = "foto-falha.jpg";

        MockMultipartFile arquivo = new MockMultipartFile(
                "arquivo",
                "foto.jpg",
                "image/jpeg",
                new byte[]{1, 2, 3}
        );

        when(usuarioRepository.findById(clienteId))
                .thenReturn(Optional.of(cliente));

        when(solicitacaoRepository.findByIdAndCliente_Id(
                solicitacaoId,
                clienteId
        )).thenReturn(Optional.of(solicitacao));

        when(anexoStorage.salvar(arquivo))
                .thenReturn(
                        new AnexoSolicitacaoStorageService.ArquivoArmazenado(
                                nomeArquivo,
                                "image/jpeg"
                        )
                );

        when(anexoRepository.save(any(AnexoSolicitacao.class)))
                .thenThrow(new IllegalStateException(
                        "Falha simulada no banco."
                ));

        assertThrows(
                IllegalStateException.class,
                () -> service.anexar(
                        clienteId,
                        solicitacaoId,
                        arquivo
                )
        );

        verify(anexoStorage).excluir(nomeArquivo);
    }

    @Test
    void naoDevePermitirAnexoEmSolicitacaoDeOutroCliente() {

        MockMultipartFile arquivo = new MockMultipartFile(
                "arquivo",
                "foto.jpg",
                "image/jpeg",
                new byte[]{1, 2, 3}
        );

        when(usuarioRepository.findById(clienteId))
                .thenReturn(Optional.of(cliente));

        when(solicitacaoRepository.findByIdAndCliente_Id(
                solicitacaoId,
                clienteId
        )).thenReturn(Optional.empty());

        ResponseStatusException excecao = assertThrows(
                ResponseStatusException.class,
                () -> service.anexar(
                        clienteId,
                        solicitacaoId,
                        arquivo
                )
        );

        assertEquals(
                HttpStatus.NOT_FOUND.value(),
                excecao.getStatusCode().value()
        );

        verifyNoInteractions(anexoStorage);
        verify(anexoRepository, never()).save(any());
    }

    @Test
    void devePermitirClienteParticipanteBaixarAnexo() {

        String nomeArquivo = "foto-participante.jpg";
        byte[] conteudo = new byte[]{10, 20, 30, 40};

        UUID anexoId = UUID.randomUUID();

        AnexoSolicitacao anexo = new AnexoSolicitacao(
                solicitacao,
                nomeArquivo,
                "image/jpeg",
                cliente
        );

        ReflectionTestUtils.setField(
                anexo,
                "id",
                anexoId
        );

        when(usuarioRepository.findById(clienteId))
                .thenReturn(Optional.of(cliente));

        when(solicitacaoRepository.findById(solicitacaoId))
                .thenReturn(Optional.of(solicitacao));

        when(anexoRepository.findByIdAndSolicitacao_Id(
                anexoId,
                solicitacaoId
        )).thenReturn(Optional.of(anexo));

        when(anexoStorage.ler(nomeArquivo))
                .thenReturn(conteudo);

        var resultado = service.obterArquivo(
                clienteId,
                solicitacaoId,
                anexoId
        );

        assertArrayEquals(conteudo, resultado.conteudo());
        assertEquals("image/jpeg", resultado.tipoMime());
        assertEquals(nomeArquivo, resultado.nomeArquivo());

        verify(anexoStorage).ler(nomeArquivo);
    }

    @Test
    void naoDevePermitirTerceiroBaixarAnexo() {

        when(usuarioRepository.findById(outroProfissionalId))
                .thenReturn(Optional.of(outroProfissionalUsuario));

        when(solicitacaoRepository.findById(solicitacaoId))
                .thenReturn(Optional.of(solicitacao));

        ResponseStatusException excecao = assertThrows(
                ResponseStatusException.class,
                () -> service.obterArquivo(
                        outroProfissionalId,
                        solicitacaoId,
                        UUID.randomUUID()
                )
        );

        assertEquals(
                HttpStatus.FORBIDDEN.value(),
                excecao.getStatusCode().value()
        );

        verifyNoInteractions(anexoRepository);
        verifyNoInteractions(anexoStorage);
    }


}
