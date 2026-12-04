
package br.com.conectaobra.service;

import br.com.conectaobra.domain.entity.*;
import br.com.conectaobra.domain.enums.*;
import br.com.conectaobra.dto.CriarAvaliacaoRequest;
import br.com.conectaobra.repository.*;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;

import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.web.server.ResponseStatusException;

import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class AvaliacaoServiceTest {

    @Mock
    private UsuarioRepository usuarioRepository;

    @Mock
    private SolicitacaoServicoRepository solicitacaoRepository;

    @Mock
    private PerfilProfissionalRepository perfilRepository;

    @Mock
    private AvaliacaoRepository avaliacaoRepository;

    @InjectMocks
    private AvaliacaoService service;

    private UUID clienteId;
    private UUID profissionalId;
    private UUID perfilId;
    private UUID solicitacaoId;
    private UUID avaliacaoId;

    private Usuario cliente;
    private Usuario profissionalUsuario;
    private PerfilProfissional perfil;
    private SolicitacaoServico solicitacao;

    @BeforeEach
    void configurar() {

        clienteId = UUID.randomUUID();
        profissionalId = UUID.randomUUID();
        perfilId = UUID.randomUUID();
        solicitacaoId = UUID.randomUUID();
        avaliacaoId = UUID.randomUUID();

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

        perfil = new PerfilProfissional(profissionalUsuario);

        ReflectionTestUtils.setField(
                perfil,
                "id",
                perfilId
        );

        CategoriaServico categoria = new CategoriaServico(
                "Construção",
                "Serviços de construção"
        );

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

        solicitacao.atualizarStatus(StatusSolicitacao.CONCLUIDA);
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

    private void prepararSolicitacaoConcluida() {

        when(usuarioRepository.findById(clienteId))
                .thenReturn(Optional.of(cliente));

        when(solicitacaoRepository.findByIdAndCliente_Id(
                solicitacaoId,
                clienteId
        )).thenReturn(Optional.of(solicitacao));
    }

    private void prepararSalvamento() {

        when(avaliacaoRepository.saveAndFlush(any(Avaliacao.class)))
                .thenAnswer(invocacao -> {

                    Avaliacao avaliacao = invocacao.getArgument(0);

                    ReflectionTestUtils.setField(
                            avaliacao,
                            "id",
                            avaliacaoId
                    );

                    ReflectionTestUtils.setField(
                            avaliacao,
                            "criadaEm",
                            OffsetDateTime.now(ZoneOffset.UTC)
                    );

                    return avaliacao;
                });
    }

    @Test
    void deveCriarAvaliacaoComSucesso() {

        prepararSolicitacaoConcluida();
        prepararSalvamento();

        CriarAvaliacaoRequest request =
                new CriarAvaliacaoRequest(
                        (short) 5,
                        "  Excelente profissional!  "
                );

        var resposta = service.criar(
                clienteId,
                solicitacaoId,
                request
        );

        assertNotNull(resposta);
        assertEquals(avaliacaoId, resposta.id());
        assertEquals(solicitacaoId, resposta.solicitacaoId());
        assertEquals((short) 5, resposta.nota());
        assertEquals(
                "Excelente profissional!",
                resposta.comentario()
        );

        ArgumentCaptor<Avaliacao> captor =
                ArgumentCaptor.forClass(Avaliacao.class);

        verify(avaliacaoRepository).saveAndFlush(captor.capture());

        Avaliacao salva = captor.getValue();

        assertEquals(cliente, salva.getCliente());
        assertEquals(perfil, salva.getProfissional());
        assertTrue(salva.getVisivel());

        verify(avaliacaoRepository)
                .existsBySolicitacao_Id(solicitacaoId);
    }

    @Test
    void naoDevePermitirQueProfissionalAvalieServico() {

        when(usuarioRepository.findById(profissionalId))
                .thenReturn(Optional.of(profissionalUsuario));

        CriarAvaliacaoRequest request =
                new CriarAvaliacaoRequest(
                        (short) 5,
                        "Bom serviço."
                );

        ResponseStatusException excecao = assertThrows(
                ResponseStatusException.class,
                () -> service.criar(
                        profissionalId,
                        solicitacaoId,
                        request
                )
        );

        assertEquals(
                HttpStatus.FORBIDDEN.value(),
                excecao.getStatusCode().value()
        );

        verifyNoInteractions(
                solicitacaoRepository,
                avaliacaoRepository
        );
    }

    @Test
    void naoDevePermitirAvaliacaoPorClienteInativo() {

        cliente.setAtivo(false);

        when(usuarioRepository.findById(clienteId))
                .thenReturn(Optional.of(cliente));

        CriarAvaliacaoRequest request =
                new CriarAvaliacaoRequest(
                        (short) 5,
                        "Bom serviço."
                );

        ResponseStatusException excecao = assertThrows(
                ResponseStatusException.class,
                () -> service.criar(
                        clienteId,
                        solicitacaoId,
                        request
                )
        );

        assertEquals(
                HttpStatus.FORBIDDEN.value(),
                excecao.getStatusCode().value()
        );

        verifyNoInteractions(
                solicitacaoRepository,
                avaliacaoRepository
        );
    }

    @Test
    void naoDeveAvaliarSolicitacaoNaoConcluida() {

        prepararSolicitacaoConcluida();

        solicitacao.atualizarStatus(
                StatusSolicitacao.EM_EXECUCAO
        );

        CriarAvaliacaoRequest request =
                new CriarAvaliacaoRequest(
                        (short) 5,
                        "Bom serviço."
                );

        ResponseStatusException excecao = assertThrows(
                ResponseStatusException.class,
                () -> service.criar(
                        clienteId,
                        solicitacaoId,
                        request
                )
        );

        assertEquals(
                HttpStatus.CONFLICT.value(),
                excecao.getStatusCode().value()
        );

        verify(avaliacaoRepository, never())
                .saveAndFlush(any());
    }

    @Test
    void naoDeveAceitarNotaForaDoIntervalo() {

        prepararSolicitacaoConcluida();

        CriarAvaliacaoRequest request =
                new CriarAvaliacaoRequest(
                        (short) 6,
                        "Bom serviço."
                );

        ResponseStatusException excecao = assertThrows(
                ResponseStatusException.class,
                () -> service.criar(
                        clienteId,
                        solicitacaoId,
                        request
                )
        );

        assertEquals(
                HttpStatus.BAD_REQUEST.value(),
                excecao.getStatusCode().value()
        );

        verify(avaliacaoRepository, never())
                .saveAndFlush(any());
    }

    @Test
    void naoDevePermitirAvaliacaoDuplicada() {

        prepararSolicitacaoConcluida();

        when(avaliacaoRepository.existsBySolicitacao_Id(
                solicitacaoId
        )).thenReturn(true);

        CriarAvaliacaoRequest request =
                new CriarAvaliacaoRequest(
                        (short) 5,
                        "Bom serviço."
                );

        ResponseStatusException excecao = assertThrows(
                ResponseStatusException.class,
                () -> service.criar(
                        clienteId,
                        solicitacaoId,
                        request
                )
        );

        assertEquals(
                HttpStatus.CONFLICT.value(),
                excecao.getStatusCode().value()
        );

        verify(avaliacaoRepository, never())
                .saveAndFlush(any());
    }

    @Test
    void deveConverterComentarioEmBrancoParaNulo() {

        prepararSolicitacaoConcluida();
        prepararSalvamento();

        CriarAvaliacaoRequest request =
                new CriarAvaliacaoRequest(
                        (short) 4,
                        "   "
                );

        service.criar(
                clienteId,
                solicitacaoId,
                request
        );

        ArgumentCaptor<Avaliacao> captor =
                ArgumentCaptor.forClass(Avaliacao.class);

        verify(avaliacaoRepository).saveAndFlush(captor.capture());

        assertNull(captor.getValue().getComentario());
    }

    @Test
    void deveTratarDuplicidadeDetectadaPeloBanco() {

        prepararSolicitacaoConcluida();

        when(avaliacaoRepository.saveAndFlush(any(Avaliacao.class)))
                .thenThrow(
                        new DataIntegrityViolationException(
                                "Avaliação duplicada."
                        )
                );

        CriarAvaliacaoRequest request =
                new CriarAvaliacaoRequest(
                        (short) 5,
                        "Bom serviço."
                );

        ResponseStatusException excecao = assertThrows(
                ResponseStatusException.class,
                () -> service.criar(
                        clienteId,
                        solicitacaoId,
                        request
                )
        );

        assertEquals(
                HttpStatus.CONFLICT.value(),
                excecao.getStatusCode().value()
        );
    }
}
