
package br.com.conectaobra.service;

import br.com.conectaobra.domain.entity.*;
import br.com.conectaobra.domain.enums.TipoUsuario;
import br.com.conectaobra.dto.ModeracaoAvaliacaoRequest;
import br.com.conectaobra.repository.*;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;

import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.http.HttpStatus;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.web.server.ResponseStatusException;

import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class AdminAvaliacaoServiceTest {

    @Mock
    private AvaliacaoRepository avaliacaoRepository;

    @Mock
    private UsuarioRepository usuarioRepository;

    @Mock
    private HistoricoModeracaoAvaliacaoRepository historicoRepository;

    @InjectMocks
    private AdminAvaliacaoService service;

    private UUID administradorId;
    private UUID avaliacaoId;
    private UUID solicitacaoId;

    private Usuario administrador;
    private Avaliacao avaliacao;

    @BeforeEach
    void configurar() {

        administradorId = UUID.randomUUID();
        avaliacaoId = UUID.randomUUID();
        solicitacaoId = UUID.randomUUID();

        administrador = criarUsuario(
                administradorId,
                "Administrador",
                "admin@exemplo.com",
                TipoUsuario.ADMIN
        );

        Usuario cliente = criarUsuario(
                UUID.randomUUID(),
                "Cliente Teste",
                "cliente@exemplo.com",
                TipoUsuario.CLIENTE
        );

        Usuario profissionalUsuario = criarUsuario(
                UUID.randomUUID(),
                "Profissional Teste",
                "profissional@exemplo.com",
                TipoUsuario.PROFISSIONAL
        );

        PerfilProfissional perfil =
                new PerfilProfissional(profissionalUsuario);

        ReflectionTestUtils.setField(
                perfil,
                "id",
                UUID.randomUUID()
        );

        CategoriaServico categoria = new CategoriaServico(
                "Construção",
                "Serviços de construção"
        );

        SolicitacaoServico solicitacao = new SolicitacaoServico(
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

        avaliacao = new Avaliacao(
                solicitacao,
                cliente,
                perfil,
                (short) 4,
                "Bom profissional."
        );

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

    private void prepararAdministrador() {
        when(usuarioRepository.findById(administradorId))
                .thenReturn(Optional.of(administrador));
    }

    @Test
    void deveListarAvaliacoesComSucesso() {

        prepararAdministrador();

        var pageable = PageRequest.of(0, 10);

        when(avaliacaoRepository.findAll(pageable))
                .thenReturn(
                        new PageImpl<>(List.of(avaliacao), pageable, 1)
                );

        var resultado = service.listar(
                administradorId,
                null,
                pageable
        );

        assertNotNull(resultado);
        assertEquals(1, resultado.getTotalElements());

        var resposta = resultado.getContent().get(0);

        assertEquals(avaliacaoId, resposta.id());
        assertEquals(solicitacaoId, resposta.solicitacaoId());
        assertEquals((short) 4, resposta.nota());
        assertTrue(resposta.visivel());

        verify(avaliacaoRepository).findAll(pageable);
    }

    @Test
    void deveListarAvaliacoesFiltrandoPorVisibilidade() {

        prepararAdministrador();

        var pageable = PageRequest.of(0, 10);

        when(avaliacaoRepository.findByVisivel(true, pageable))
                .thenReturn(
                        new PageImpl<>(List.of(avaliacao), pageable, 1)
                );

        var resultado = service.listar(
                administradorId,
                true,
                pageable
        );

        assertEquals(1, resultado.getTotalElements());
        assertTrue(resultado.getContent().get(0).visivel());

        verify(avaliacaoRepository)
                .findByVisivel(true, pageable);

        verify(avaliacaoRepository, never())
                .findAll(any(org.springframework.data.domain.Pageable.class));
    }

    @Test
    void deveOcultarAvaliacaoERegistrarHistorico() {

        prepararAdministrador();

        when(avaliacaoRepository.findById(avaliacaoId))
                .thenReturn(Optional.of(avaliacao));

        ModeracaoAvaliacaoRequest request =
                new ModeracaoAvaliacaoRequest(
                        false,
                        "  Conteúdo inadequado.  "
                );

        var resposta = service.moderar(
                administradorId,
                avaliacaoId,
                request
        );

        assertFalse(avaliacao.getVisivel());
        assertFalse(resposta.visivel());

        verify(avaliacaoRepository).save(avaliacao);

        ArgumentCaptor<HistoricoModeracaoAvaliacao> captor =
                ArgumentCaptor.forClass(
                        HistoricoModeracaoAvaliacao.class
                );

        verify(historicoRepository).save(captor.capture());

        HistoricoModeracaoAvaliacao historico = captor.getValue();

        assertEquals(avaliacao, historico.getAvaliacao());
        assertEquals(administrador, historico.getAdministrador());
        assertTrue(historico.getVisibilidadeAnterior());
        assertFalse(historico.getVisibilidadeNova());
        assertEquals(
                "Conteúdo inadequado.",
                historico.getMotivo()
        );
    }

    @Test
    void deveRestaurarAvaliacaoERegistrarHistorico() {

        prepararAdministrador();

        avaliacao.setVisivel(false);

        when(avaliacaoRepository.findById(avaliacaoId))
                .thenReturn(Optional.of(avaliacao));

        ModeracaoAvaliacaoRequest request =
                new ModeracaoAvaliacaoRequest(
                        true,
                        "  Avaliação revisada e aprovada.  "
                );

        var resposta = service.moderar(
                administradorId,
                avaliacaoId,
                request
        );

        assertTrue(avaliacao.getVisivel());
        assertTrue(resposta.visivel());

        verify(avaliacaoRepository).save(avaliacao);

        ArgumentCaptor<HistoricoModeracaoAvaliacao> captor =
                ArgumentCaptor.forClass(
                        HistoricoModeracaoAvaliacao.class
                );

        verify(historicoRepository).save(captor.capture());

        HistoricoModeracaoAvaliacao historico = captor.getValue();

        assertFalse(historico.getVisibilidadeAnterior());
        assertTrue(historico.getVisibilidadeNova());

        assertEquals(
                "Avaliação revisada e aprovada.",
                historico.getMotivo()
        );
    }

    @Test
    void naoDevePermitirModeracaoPorUsuarioQueNaoSejaAdmin() {

        Usuario cliente = criarUsuario(
                UUID.randomUUID(),
                "Cliente",
                "cliente@exemplo.com",
                TipoUsuario.CLIENTE
        );

        when(usuarioRepository.findById(administradorId))
                .thenReturn(Optional.of(cliente));

        ResponseStatusException excecao = assertThrows(
                ResponseStatusException.class,
                () -> service.listar(
                        administradorId,
                        null,
                        PageRequest.of(0, 10)
                )
        );

        assertEquals(
                HttpStatus.FORBIDDEN.value(),
                excecao.getStatusCode().value()
        );

        verifyNoInteractions(
                avaliacaoRepository,
                historicoRepository
        );
    }

    @Test
    void naoDevePermitirModeracaoPorAdministradorInativo() {

        administrador.setAtivo(false);

        prepararAdministrador();

        ResponseStatusException excecao = assertThrows(
                ResponseStatusException.class,
                () -> service.listar(
                        administradorId,
                        null,
                        PageRequest.of(0, 10)
                )
        );

        assertEquals(
                HttpStatus.FORBIDDEN.value(),
                excecao.getStatusCode().value()
        );

        verifyNoInteractions(
                avaliacaoRepository,
                historicoRepository
        );
    }

    @Test
    void naoDevePermitirModeracaoSemMotivo() {

        prepararAdministrador();

        ModeracaoAvaliacaoRequest request =
                new ModeracaoAvaliacaoRequest(
                        false,
                        "   "
                );

        ResponseStatusException excecao = assertThrows(
                ResponseStatusException.class,
                () -> service.moderar(
                        administradorId,
                        avaliacaoId,
                        request
                )
        );

        assertEquals(
                HttpStatus.BAD_REQUEST.value(),
                excecao.getStatusCode().value()
        );

        verifyNoInteractions(
                avaliacaoRepository,
                historicoRepository
        );
    }

    @Test
    void naoDeveAlterarAvaliacaoParaMesmaVisibilidade() {

        prepararAdministrador();

        when(avaliacaoRepository.findById(avaliacaoId))
                .thenReturn(Optional.of(avaliacao));

        ModeracaoAvaliacaoRequest request =
                new ModeracaoAvaliacaoRequest(
                        true,
                        "Revisão administrativa."
                );

        ResponseStatusException excecao = assertThrows(
                ResponseStatusException.class,
                () -> service.moderar(
                        administradorId,
                        avaliacaoId,
                        request
                )
        );

        assertEquals(
                HttpStatus.CONFLICT.value(),
                excecao.getStatusCode().value()
        );

        verify(avaliacaoRepository, never()).save(any());
        verifyNoInteractions(historicoRepository);
    }

    @Test
    void deveListarHistoricoDeModeracao() {

        prepararAdministrador();

        when(avaliacaoRepository.existsById(avaliacaoId))
                .thenReturn(true);

        when(historicoRepository
                .findByAvaliacao_IdOrderByCriadoEmDesc(avaliacaoId))
                .thenReturn(List.of());

        var resultado = service.listarHistorico(
                administradorId,
                avaliacaoId
        );

        assertNotNull(resultado);
        assertTrue(resultado.isEmpty());

        verify(historicoRepository)
                .findByAvaliacao_IdOrderByCriadoEmDesc(avaliacaoId);
    }
}
