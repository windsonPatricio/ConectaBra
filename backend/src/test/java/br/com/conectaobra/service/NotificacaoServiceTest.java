
package br.com.conectaobra.service;

import br.com.conectaobra.domain.entity.*;
import br.com.conectaobra.domain.enums.TipoNotificacao;
import br.com.conectaobra.domain.enums.TipoUsuario;
import br.com.conectaobra.repository.NotificacaoRepository;
import br.com.conectaobra.repository.UsuarioRepository;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;

import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.http.HttpStatus;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class NotificacaoServiceTest {

    @Mock
    private NotificacaoRepository notificacaoRepository;

    @Mock
    private UsuarioRepository usuarioRepository;

    @InjectMocks
    private NotificacaoService notificacaoService;

    private UUID usuarioId;
    private UUID solicitacaoId;
    private UUID notificacaoId;

    private Usuario usuario;
    private SolicitacaoServico solicitacao;
    private Notificacao notificacao;

    @BeforeEach
    void configurar() {

        usuarioId = UUID.randomUUID();
        solicitacaoId = UUID.randomUUID();
        notificacaoId = UUID.randomUUID();

        usuario = new Usuario(
                "Usuário Teste",
                "teste@exemplo.com",
                "84999999999",
                "hash-da-senha",
                TipoUsuario.CLIENTE
        );

        ReflectionTestUtils.setField(
                usuario,
                "id",
                usuarioId
        );

        Usuario profissionalUsuario = new Usuario(
                "Profissional Teste",
                "profissional@exemplo.com",
                "84988888888",
                "hash-da-senha",
                TipoUsuario.PROFISSIONAL
        );

        PerfilProfissional perfil =
                new PerfilProfissional(profissionalUsuario);

        CategoriaServico categoria =
                new CategoriaServico(
                        "Construção",
                        "Serviços de construção"
                );

        solicitacao = new SolicitacaoServico(
                usuario,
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

        notificacao = criarNotificacao(notificacaoId);
    }

    private Notificacao criarNotificacao(UUID id) {

        Notificacao nova = new Notificacao(
                usuario,
                solicitacao,
                TipoNotificacao.NOVA_SOLICITACAO,
                "Nova solicitação",
                "Você recebeu uma nova solicitação."
        );

        ReflectionTestUtils.setField(
                nova,
                "id",
                id
        );

        return nova;
    }

    private void configurarUsuarioAtivo() {
        when(usuarioRepository.findById(usuarioId))
                .thenReturn(Optional.of(usuario));
    }

    @Test
    void deveCriarNotificacaoComSucesso() {

        when(notificacaoRepository.save(any(Notificacao.class)))
                .thenAnswer(invocacao -> invocacao.getArgument(0));

        Notificacao resultado = notificacaoService.criar(
                usuario,
                solicitacao,
                TipoNotificacao.NOVA_SOLICITACAO,
                "Nova solicitação",
                "Você recebeu uma nova solicitação."
        );

        assertNotNull(resultado);
        assertEquals(usuario, resultado.getDestinatario());
        assertEquals(solicitacao, resultado.getSolicitacao());
        assertEquals(
                TipoNotificacao.NOVA_SOLICITACAO,
                resultado.getTipo()
        );
        assertEquals("Nova solicitação", resultado.getTitulo());
        assertFalse(resultado.getLida());

        verify(notificacaoRepository).save(
                any(Notificacao.class)
        );
    }

    @Test
    void deveListarNotificacoesDoUsuario() {

        configurarUsuarioAtivo();

        var pageable = PageRequest.of(0, 20);

        when(notificacaoRepository
                .findByDestinatario_IdOrderByCriadaEmDesc(
                        usuarioId,
                        pageable
                ))
                .thenReturn(
                        new PageImpl<>(List.of(notificacao), pageable, 1)
                );

        var resultado = notificacaoService.listar(
                usuarioId,
                pageable
        );

        assertNotNull(resultado);
        assertEquals(1, resultado.getTotalElements());
        assertEquals(1, resultado.getContent().size());

        verify(notificacaoRepository)
                .findByDestinatario_IdOrderByCriadaEmDesc(
                        usuarioId,
                        pageable
                );
    }

    @Test
    void naoDevePermitirMaisDe50NotificacoesPorPagina() {

        configurarUsuarioAtivo();

        var pageable = PageRequest.of(0, 51);

        ResponseStatusException excecao = assertThrows(
                ResponseStatusException.class,
                () -> notificacaoService.listar(
                        usuarioId,
                        pageable
                )
        );

        assertEquals(
                HttpStatus.BAD_REQUEST.value(),
                excecao.getStatusCode().value()
        );

        verifyNoInteractions(notificacaoRepository);
    }

    @Test
    void deveContarNotificacoesNaoLidas() {

        configurarUsuarioAtivo();

        when(notificacaoRepository
                .countByDestinatario_IdAndLidaFalse(usuarioId))
                .thenReturn(4L);

        long quantidade = notificacaoService.contarNaoLidas(
                usuarioId
        );

        assertEquals(4L, quantidade);

        verify(notificacaoRepository)
                .countByDestinatario_IdAndLidaFalse(usuarioId);
    }

    @Test
    void deveMarcarNotificacaoComoLida() {

        configurarUsuarioAtivo();

        when(notificacaoRepository
                .findByIdAndDestinatario_Id(
                        notificacaoId,
                        usuarioId
                ))
                .thenReturn(Optional.of(notificacao));

        when(notificacaoRepository.save(notificacao))
                .thenReturn(notificacao);

        var resultado = notificacaoService.marcarComoLida(
                usuarioId,
                notificacaoId
        );

        assertNotNull(resultado);
        assertTrue(notificacao.getLida());
        assertNotNull(notificacao.getLidaEm());

        verify(notificacaoRepository)
                .save(notificacao);
    }

    @Test
    void naoDevePermitirLerNotificacaoDeOutroUsuario() {

        configurarUsuarioAtivo();

        when(notificacaoRepository
                .findByIdAndDestinatario_Id(
                        notificacaoId,
                        usuarioId
                ))
                .thenReturn(Optional.empty());

        ResponseStatusException excecao = assertThrows(
                ResponseStatusException.class,
                () -> notificacaoService.marcarComoLida(
                        usuarioId,
                        notificacaoId
                )
        );

        assertEquals(
                HttpStatus.NOT_FOUND.value(),
                excecao.getStatusCode().value()
        );

        verify(notificacaoRepository, never())
                .save(any(Notificacao.class));
    }

    @Test
    void deveMarcarTodasNotificacoesComoLidas() {

        configurarUsuarioAtivo();

        Notificacao segunda = criarNotificacao(
                UUID.randomUUID()
        );

        List<Notificacao> notificacoes = List.of(
                notificacao,
                segunda
        );

        when(notificacaoRepository
                .findByDestinatario_IdAndLidaFalse(usuarioId))
                .thenReturn(notificacoes);

        notificacaoService.marcarTodasComoLidas(usuarioId);

        assertTrue(notificacao.getLida());
        assertNotNull(notificacao.getLidaEm());

        assertTrue(segunda.getLida());
        assertNotNull(segunda.getLidaEm());

        verify(notificacaoRepository)
                .saveAll(notificacoes);
    }

    @Test
    void naoDevePermitirAcessoDeUsuarioInativo() {

        usuario.setAtivo(false);

        when(usuarioRepository.findById(usuarioId))
                .thenReturn(Optional.of(usuario));

        ResponseStatusException excecao = assertThrows(
                ResponseStatusException.class,
                () -> notificacaoService.contarNaoLidas(
                        usuarioId
                )
        );

        assertEquals(
                HttpStatus.FORBIDDEN.value(),
                excecao.getStatusCode().value()
        );

        verifyNoInteractions(notificacaoRepository);
    }
}
