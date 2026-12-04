
package br.com.conectaobra.service;

import br.com.conectaobra.domain.entity.Usuario;
import br.com.conectaobra.domain.enums.TipoUsuario;
import br.com.conectaobra.exception.CredenciaisInvalidasException;
import br.com.conectaobra.exception.EmailJaCadastradoException;
import br.com.conectaobra.repository.PerfilProfissionalRepository;
import br.com.conectaobra.repository.UsuarioRepository;
import br.com.conectaobra.dto.CadastroRequest;
import br.com.conectaobra.dto.LoginRequest;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;

import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtEncoder;
import org.springframework.security.oauth2.jwt.JwtEncoderParameters;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class AuthServiceTest {

    @Mock
    private UsuarioRepository usuarioRepository;

    @Mock
    private PerfilProfissionalRepository perfilRepository;

    @Mock
    private PasswordEncoder passwordEncoder;

    @Mock
    private JwtEncoder jwtEncoder;

    private AuthService authService;

    @BeforeEach
    void configurar() {
        authService = new AuthService(
                usuarioRepository,
                perfilRepository,
                passwordEncoder,
                jwtEncoder,
                900_000L
        );
    }

    private void configurarJwt() {
        Jwt jwt = mock(Jwt.class);

        when(jwt.getTokenValue()).thenReturn("token-de-teste");

        when(jwtEncoder.encode(any(JwtEncoderParameters.class)))
                .thenReturn(jwt);
    }

    private void configurarSalvamentoUsuario() {
        when(usuarioRepository.save(any(Usuario.class)))
                .thenAnswer(invocacao -> {
                    Usuario usuario = invocacao.getArgument(0);

                    ReflectionTestUtils.setField(
                            usuario,
                            "id",
                            UUID.randomUUID()
                    );

                    return usuario;
                });
    }

    private Usuario criarUsuario(
            TipoUsuario tipo,
            boolean ativo
    ) {
        Usuario usuario = new Usuario(
                "Usuário Teste",
                "teste@exemplo.com",
                "84999999999",
                "hash-da-senha",
                tipo
        );

        usuario.setAtivo(ativo);

        ReflectionTestUtils.setField(
                usuario,
                "id",
                UUID.randomUUID()
        );

        return usuario;
    }

    @Test
    void deveCadastrarClienteComSucesso() {
        configurarJwt();
        configurarSalvamentoUsuario();

        when(usuarioRepository.existsByEmailIgnoreCase(
                "teste@exemplo.com"
        )).thenReturn(false);

        when(passwordEncoder.encode("Senha123!"))
                .thenReturn("hash-da-senha");

        CadastroRequest request = new CadastroRequest(
                "  Usuário Teste  ",
                " TESTE@EXEMPLO.COM ",
                " 84999999999 ",
                "Senha123!",
                TipoUsuario.CLIENTE
        );

        var resposta = authService.cadastrar(request);

        assertNotNull(resposta);

        ArgumentCaptor<Usuario> captor =
                ArgumentCaptor.forClass(Usuario.class);

        verify(usuarioRepository).save(captor.capture());

        Usuario salvo = captor.getValue();

        assertEquals("Usuário Teste", salvo.getNome());
        assertEquals("teste@exemplo.com", salvo.getEmail());
        assertEquals("84999999999", salvo.getTelefone());
        assertEquals(TipoUsuario.CLIENTE, salvo.getTipo());
        assertEquals("hash-da-senha", salvo.getSenhaHash());
        assertTrue(salvo.getAtivo());

        verify(passwordEncoder).encode("Senha123!");
        verify(perfilRepository, never()).save(any());
        verify(jwtEncoder).encode(any(JwtEncoderParameters.class));
    }

    @Test
    void deveCadastrarProfissionalECriarPerfil() {
        configurarJwt();
        configurarSalvamentoUsuario();

        when(usuarioRepository.existsByEmailIgnoreCase(
                "profissional@exemplo.com"
        )).thenReturn(false);

        when(passwordEncoder.encode("Senha123!"))
                .thenReturn("hash-da-senha");

        CadastroRequest request = new CadastroRequest(
                "Profissional Teste",
                "profissional@exemplo.com",
                "84999999999",
                "Senha123!",
                TipoUsuario.PROFISSIONAL
        );

        var resposta = authService.cadastrar(request);

        assertNotNull(resposta);

        verify(usuarioRepository).save(any(Usuario.class));
        verify(perfilRepository).save(any());
        verify(jwtEncoder).encode(any(JwtEncoderParameters.class));
    }

    @Test
    void naoDevePermitirCadastroPublicoDeAdministrador() {
        CadastroRequest request = new CadastroRequest(
                "Administrador",
                "admin@exemplo.com",
                "84999999999",
                "Senha123!",
                TipoUsuario.ADMIN
        );

        assertThrows(
                IllegalArgumentException.class,
                () -> authService.cadastrar(request)
        );

        verifyNoInteractions(usuarioRepository);
        verifyNoInteractions(perfilRepository);
        verifyNoInteractions(passwordEncoder);
        verifyNoInteractions(jwtEncoder);
    }

    @Test
    void naoDeveCadastrarEmailDuplicado() {
        when(usuarioRepository.existsByEmailIgnoreCase(
                "teste@exemplo.com"
        )).thenReturn(true);

        CadastroRequest request = new CadastroRequest(
                "Usuário Teste",
                "TESTE@EXEMPLO.COM",
                "84999999999",
                "Senha123!",
                TipoUsuario.CLIENTE
        );

        assertThrows(
                EmailJaCadastradoException.class,
                () -> authService.cadastrar(request)
        );

        verify(usuarioRepository, never()).save(any());
        verify(passwordEncoder, never()).encode(any());
    }

    @Test
    void naoDeveCadastrarSenhaComMaisDe72Bytes() {
        when(usuarioRepository.existsByEmailIgnoreCase(
                "teste@exemplo.com"
        )).thenReturn(false);

        String senhaLonga = "á".repeat(37);

        CadastroRequest request = new CadastroRequest(
                "Usuário Teste",
                "teste@exemplo.com",
                "84999999999",
                senhaLonga,
                TipoUsuario.CLIENTE
        );

        assertTrue(
                senhaLonga.getBytes(
                        java.nio.charset.StandardCharsets.UTF_8
                ).length > 72
        );

        assertThrows(
                IllegalArgumentException.class,
                () -> authService.cadastrar(request)
        );

        verify(usuarioRepository, never()).save(any());
        verify(passwordEncoder, never()).encode(any());
    }

    @Test
    void deveRealizarLoginComCredenciaisValidas() {
        configurarJwt();

        Usuario usuario = criarUsuario(
                TipoUsuario.CLIENTE,
                true
        );

        when(usuarioRepository.findByEmailIgnoreCase(
                "teste@exemplo.com"
        )).thenReturn(Optional.of(usuario));

        when(passwordEncoder.matches(
                "Senha123!",
                "hash-da-senha"
        )).thenReturn(true);

        LoginRequest request = new LoginRequest(
                " TESTE@EXEMPLO.COM ",
                "Senha123!"
        );

        var resposta = authService.login(request);

        assertNotNull(resposta);

        verify(usuarioRepository).findByEmailIgnoreCase(
                "teste@exemplo.com"
        );

        verify(passwordEncoder).matches(
                "Senha123!",
                "hash-da-senha"
        );

        verify(jwtEncoder).encode(any(JwtEncoderParameters.class));
    }

    @Test
    void naoDeveRealizarLoginComSenhaIncorreta() {
        Usuario usuario = criarUsuario(
                TipoUsuario.CLIENTE,
                true
        );

        when(usuarioRepository.findByEmailIgnoreCase(
                "teste@exemplo.com"
        )).thenReturn(Optional.of(usuario));

        when(passwordEncoder.matches(
                "SenhaErrada",
                "hash-da-senha"
        )).thenReturn(false);

        LoginRequest request = new LoginRequest(
                "teste@exemplo.com",
                "SenhaErrada"
        );

        assertThrows(
                CredenciaisInvalidasException.class,
                () -> authService.login(request)
        );

        verify(jwtEncoder, never()).encode(any());
    }

    @Test
    void naoDeveRealizarLoginComUsuarioInativo() {
        Usuario usuario = criarUsuario(
                TipoUsuario.CLIENTE,
                false
        );

        when(usuarioRepository.findByEmailIgnoreCase(
                "teste@exemplo.com"
        )).thenReturn(Optional.of(usuario));

        LoginRequest request = new LoginRequest(
                "teste@exemplo.com",
                "Senha123!"
        );

        assertThrows(
                CredenciaisInvalidasException.class,
                () -> authService.login(request)
        );

        verify(passwordEncoder, never()).matches(any(), any());
        verify(jwtEncoder, never()).encode(any());
    }

    @Test
    void naoDeveRealizarLoginComEmailInexistente() {
        when(usuarioRepository.findByEmailIgnoreCase(
                "inexistente@exemplo.com"
        )).thenReturn(Optional.empty());

        LoginRequest request = new LoginRequest(
                "inexistente@exemplo.com",
                "Senha123!"
        );

        assertThrows(
                CredenciaisInvalidasException.class,
                () -> authService.login(request)
        );

        verify(passwordEncoder, never()).matches(any(), any());
        verify(jwtEncoder, never()).encode(any());
    }
}
