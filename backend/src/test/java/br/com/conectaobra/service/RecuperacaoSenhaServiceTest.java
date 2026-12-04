
package br.com.conectaobra.service;

import br.com.conectaobra.domain.entity.RecuperacaoSenha;
import br.com.conectaobra.domain.entity.Usuario;
import br.com.conectaobra.domain.enums.TipoUsuario;
import br.com.conectaobra.dto.RedefinirSenhaRequest;
import br.com.conectaobra.dto.SolicitarRecuperacaoSenhaRequest;
import br.com.conectaobra.repository.RecuperacaoSenhaRepository;
import br.com.conectaobra.repository.UsuarioRepository;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;

import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.web.server.ResponseStatusException;

import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.Optional;
import java.util.UUID;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class RecuperacaoSenhaServiceTest {

    private static final String EMAIL = "teste@exemplo.com";
    private static final String HASH_CODIGO = "hash-codigo";
    private static final String SENHA_ANTIGA = "hash-antigo";

    @Mock
    private RecuperacaoSenhaRepository recuperacaoRepository;

    @Mock
    private UsuarioRepository usuarioRepository;

    @Mock
    private PasswordEncoder passwordEncoder;

    @Mock
    private EmailService emailService;

    @InjectMocks
    private RecuperacaoSenhaService recuperacaoService;

    private Usuario criarUsuario(boolean ativo) {
        Usuario usuario = new Usuario(
                "Usuário Teste",
                EMAIL,
                "84999999999",
                SENHA_ANTIGA,
                TipoUsuario.CLIENTE
        );

        usuario.setAtivo(ativo);

        ReflectionTestUtils.setField(
                usuario,
                "id",
                UUID.randomUUID()
        );

        return usuario;
    }

    private RecuperacaoSenha criarRecuperacao(
            Usuario usuario,
            OffsetDateTime expiraEm,
            OffsetDateTime criadoEm,
            short tentativas
    ) {
        RecuperacaoSenha recuperacao = new RecuperacaoSenha(
                usuario,
                HASH_CODIGO,
                expiraEm
        );

        ReflectionTestUtils.setField(
                recuperacao,
                "criadoEm",
                criadoEm
        );

        ReflectionTestUtils.setField(
                recuperacao,
                "tentativas",
                tentativas
        );

        return recuperacao;
    }

    private String extrairCodigoDoEmail(String mensagem) {
        Matcher matcher = Pattern.compile("\\b\\d{6}\\b")
                .matcher(mensagem);

        assertTrue(
                matcher.find(),
                "O e-mail deve conter um código de seis dígitos."
        );

        return matcher.group();
    }

    @Test
    void naoDeveEnviarCodigoParaEmailInexistente() {
        when(usuarioRepository.findByEmailIgnoreCase(EMAIL))
                .thenReturn(Optional.empty());

        recuperacaoService.solicitar(
                new SolicitarRecuperacaoSenhaRequest(
                        " TESTE@EXEMPLO.COM "
                )
        );

        verify(usuarioRepository).findByEmailIgnoreCase(EMAIL);

        verifyNoInteractions(
                recuperacaoRepository,
                passwordEncoder,
                emailService
        );
    }

    @Test
    void naoDeveEnviarCodigoParaUsuarioInativo() {
        Usuario usuario = criarUsuario(false);

        when(usuarioRepository.findByEmailIgnoreCase(EMAIL))
                .thenReturn(Optional.of(usuario));

        recuperacaoService.solicitar(
                new SolicitarRecuperacaoSenhaRequest(EMAIL)
        );

        verifyNoInteractions(
                recuperacaoRepository,
                passwordEncoder,
                emailService
        );
    }

    @Test
    void deveGerarCodigoDeSeisDigitosEEnviarEmail() {
        Usuario usuario = criarUsuario(true);

        when(usuarioRepository.findByEmailIgnoreCase(EMAIL))
                .thenReturn(Optional.of(usuario));

        when(recuperacaoRepository
                .findFirstByUsuario_IdOrderByCriadoEmDesc(
                        usuario.getId()
                ))
                .thenReturn(Optional.empty());

        when(passwordEncoder.encode(anyString()))
                .thenReturn(HASH_CODIGO);

        ArgumentCaptor<RecuperacaoSenha> recuperacaoCaptor =
                ArgumentCaptor.forClass(RecuperacaoSenha.class);

        ArgumentCaptor<String> mensagemCaptor =
                ArgumentCaptor.forClass(String.class);

        recuperacaoService.solicitar(
                new SolicitarRecuperacaoSenhaRequest(EMAIL)
        );

        verify(recuperacaoRepository).save(
                recuperacaoCaptor.capture()
        );

        verify(emailService).enviarEmail(
                eq(EMAIL),
                anyString(),
                mensagemCaptor.capture()
        );

        String codigo = extrairCodigoDoEmail(
                mensagemCaptor.getValue()
        );

        assertTrue(codigo.matches("\\d{6}"));

        RecuperacaoSenha salva = recuperacaoCaptor.getValue();

        assertEquals(HASH_CODIGO, salva.getCodigoHash());

        OffsetDateTime agora = OffsetDateTime.now(ZoneOffset.UTC);

        assertTrue(
                salva.getExpiraEm().isAfter(
                        agora.plusMinutes(9)
                )
        );

        assertTrue(
                salva.getExpiraEm().isBefore(
                        agora.plusMinutes(11)
                )
        );

        verify(passwordEncoder).encode(codigo);
    }

    @Test
    void naoDeveEnviarNovoCodigoDentroDoIntervaloDe60Segundos() {
        Usuario usuario = criarUsuario(true);

        RecuperacaoSenha anterior = criarRecuperacao(
                usuario,
                OffsetDateTime.now(ZoneOffset.UTC).plusMinutes(10),
                OffsetDateTime.now(ZoneOffset.UTC).minusSeconds(30),
                (short) 0
        );

        when(usuarioRepository.findByEmailIgnoreCase(EMAIL))
                .thenReturn(Optional.of(usuario));

        when(recuperacaoRepository
                .findFirstByUsuario_IdOrderByCriadoEmDesc(
                        usuario.getId()
                ))
                .thenReturn(Optional.of(anterior));

        recuperacaoService.solicitar(
                new SolicitarRecuperacaoSenhaRequest(EMAIL)
        );

        verify(recuperacaoRepository, never()).save(any());
        verifyNoInteractions(passwordEncoder, emailService);
    }

    @Test
    void deveInvalidarCodigoAnteriorAoGerarUmNovo() {
        Usuario usuario = criarUsuario(true);

        RecuperacaoSenha anterior = criarRecuperacao(
                usuario,
                OffsetDateTime.now(ZoneOffset.UTC).plusMinutes(10),
                OffsetDateTime.now(ZoneOffset.UTC).minusSeconds(61),
                (short) 0
        );

        when(usuarioRepository.findByEmailIgnoreCase(EMAIL))
                .thenReturn(Optional.of(usuario));

        when(recuperacaoRepository
                .findFirstByUsuario_IdOrderByCriadoEmDesc(
                        usuario.getId()
                ))
                .thenReturn(Optional.of(anterior));

        when(passwordEncoder.encode(anyString()))
                .thenReturn(HASH_CODIGO);

        recuperacaoService.solicitar(
                new SolicitarRecuperacaoSenhaRequest(EMAIL)
        );

        assertNotNull(anterior.getUtilizadoEm());

        verify(recuperacaoRepository).save(
                any(RecuperacaoSenha.class)
        );

        verify(emailService).enviarEmail(
                eq(EMAIL),
                anyString(),
                anyString()
        );
    }

    @Test
    void deveRedefinirSenhaComCodigoValido() {
        Usuario usuario = criarUsuario(true);

        RecuperacaoSenha recuperacao = criarRecuperacao(
                usuario,
                OffsetDateTime.now(ZoneOffset.UTC).plusMinutes(10),
                OffsetDateTime.now(ZoneOffset.UTC).minusMinutes(1),
                (short) 0
        );

        when(usuarioRepository.findByEmailIgnoreCase(EMAIL))
                .thenReturn(Optional.of(usuario));

        when(recuperacaoRepository
                .findFirstByUsuario_IdAndUtilizadoEmIsNullOrderByCriadoEmDesc(
                        usuario.getId()
                ))
                .thenReturn(Optional.of(recuperacao));

        when(passwordEncoder.matches("123456", HASH_CODIGO))
                .thenReturn(true);

        when(passwordEncoder.encode("NovaSenha123!"))
                .thenReturn("novo-hash");

        boolean resultado = recuperacaoService.redefinir(
                new RedefinirSenhaRequest(
                        " TESTE@EXEMPLO.COM ",
                        "123456",
                        "NovaSenha123!"
                )
        );

        assertTrue(resultado);
        assertEquals("novo-hash", usuario.getSenhaHash());
        assertNotNull(recuperacao.getUtilizadoEm());

        verify(passwordEncoder).encode("NovaSenha123!");
    }

    @Test
    void deveRegistrarTentativaQuandoCodigoEstiverIncorreto() {
        Usuario usuario = criarUsuario(true);

        RecuperacaoSenha recuperacao = criarRecuperacao(
                usuario,
                OffsetDateTime.now(ZoneOffset.UTC).plusMinutes(10),
                OffsetDateTime.now(ZoneOffset.UTC).minusMinutes(1),
                (short) 0
        );

        when(usuarioRepository.findByEmailIgnoreCase(EMAIL))
                .thenReturn(Optional.of(usuario));

        when(recuperacaoRepository
                .findFirstByUsuario_IdAndUtilizadoEmIsNullOrderByCriadoEmDesc(
                        usuario.getId()
                ))
                .thenReturn(Optional.of(recuperacao));

        when(passwordEncoder.matches("999999", HASH_CODIGO))
                .thenReturn(false);

        boolean resultado = recuperacaoService.redefinir(
                new RedefinirSenhaRequest(
                        EMAIL,
                        "999999",
                        "NovaSenha123!"
                )
        );

        assertFalse(resultado);
        assertEquals((short) 1, recuperacao.getTentativas());
        assertNull(recuperacao.getUtilizadoEm());

        verify(passwordEncoder, never()).encode(anyString());
    }

    @Test
    void deveBloquearCodigoAposCincoTentativasIncorretas() {
        Usuario usuario = criarUsuario(true);

        RecuperacaoSenha recuperacao = criarRecuperacao(
                usuario,
                OffsetDateTime.now(ZoneOffset.UTC).plusMinutes(10),
                OffsetDateTime.now(ZoneOffset.UTC).minusMinutes(1),
                (short) 4
        );

        when(usuarioRepository.findByEmailIgnoreCase(EMAIL))
                .thenReturn(Optional.of(usuario));

        when(recuperacaoRepository
                .findFirstByUsuario_IdAndUtilizadoEmIsNullOrderByCriadoEmDesc(
                        usuario.getId()
                ))
                .thenReturn(Optional.of(recuperacao));

        when(passwordEncoder.matches("999999", HASH_CODIGO))
                .thenReturn(false);

        boolean resultado = recuperacaoService.redefinir(
                new RedefinirSenhaRequest(
                        EMAIL,
                        "999999",
                        "NovaSenha123!"
                )
        );

        assertFalse(resultado);
        assertEquals((short) 5, recuperacao.getTentativas());
        assertNotNull(recuperacao.getUtilizadoEm());
    }

    @Test
    void naoDeveAceitarCodigoExpirado() {
        Usuario usuario = criarUsuario(true);

        RecuperacaoSenha recuperacao = criarRecuperacao(
                usuario,
                OffsetDateTime.now(ZoneOffset.UTC).minusMinutes(1),
                OffsetDateTime.now(ZoneOffset.UTC).minusMinutes(11),
                (short) 0
        );

        when(usuarioRepository.findByEmailIgnoreCase(EMAIL))
                .thenReturn(Optional.of(usuario));

        when(recuperacaoRepository
                .findFirstByUsuario_IdAndUtilizadoEmIsNullOrderByCriadoEmDesc(
                        usuario.getId()
                ))
                .thenReturn(Optional.of(recuperacao));

        boolean resultado = recuperacaoService.redefinir(
                new RedefinirSenhaRequest(
                        EMAIL,
                        "123456",
                        "NovaSenha123!"
                )
        );

        assertFalse(resultado);
        assertNotNull(recuperacao.getUtilizadoEm());

        verify(passwordEncoder, never()).matches(anyString(), anyString());
        verify(passwordEncoder, never()).encode(anyString());
    }

    @Test
    void naoDeveAlterarSenhaComMaisDe72Bytes() {
        Usuario usuario = criarUsuario(true);

        RecuperacaoSenha recuperacao = criarRecuperacao(
                usuario,
                OffsetDateTime.now(ZoneOffset.UTC).plusMinutes(10),
                OffsetDateTime.now(ZoneOffset.UTC).minusMinutes(1),
                (short) 0
        );

        when(usuarioRepository.findByEmailIgnoreCase(EMAIL))
                .thenReturn(Optional.of(usuario));

        when(recuperacaoRepository
                .findFirstByUsuario_IdAndUtilizadoEmIsNullOrderByCriadoEmDesc(
                        usuario.getId()
                ))
                .thenReturn(Optional.of(recuperacao));

        when(passwordEncoder.matches("123456", HASH_CODIGO))
                .thenReturn(true);

        String senhaLonga = "á".repeat(37);

        assertTrue(
                senhaLonga.getBytes(
                        java.nio.charset.StandardCharsets.UTF_8
                ).length > 72
        );

        assertThrows(
                ResponseStatusException.class,
                () -> recuperacaoService.redefinir(
                        new RedefinirSenhaRequest(
                                EMAIL,
                                "123456",
                                senhaLonga
                        )
                )
        );

        assertEquals(SENHA_ANTIGA, usuario.getSenhaHash());
        assertNull(recuperacao.getUtilizadoEm());

        verify(passwordEncoder, never()).encode(senhaLonga);
    }
}
