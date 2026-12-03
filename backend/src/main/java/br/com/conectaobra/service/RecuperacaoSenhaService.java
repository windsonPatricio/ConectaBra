package br.com.conectaobra.service;

import br.com.conectaobra.domain.entity.RecuperacaoSenha;
import br.com.conectaobra.domain.entity.Usuario;
import br.com.conectaobra.dto.RedefinirSenhaRequest;
import br.com.conectaobra.dto.SolicitarRecuperacaoSenhaRequest;
import br.com.conectaobra.repository.RecuperacaoSenhaRepository;
import br.com.conectaobra.repository.UsuarioRepository;

import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.nio.charset.StandardCharsets;
import java.security.SecureRandom;
import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.Locale;

@Service
public class RecuperacaoSenhaService {

    private static final int VALIDADE_MINUTOS = 10;
    private static final int MAX_TENTATIVAS = 5;
    private static final int INTERVALO_SOLICITACAO_SEGUNDOS = 60;

    private final RecuperacaoSenhaRepository recuperacaoRepository;
    private final UsuarioRepository usuarioRepository;
    private final PasswordEncoder passwordEncoder;
    private final EmailService emailService;

    private final SecureRandom secureRandom = new SecureRandom();

    public RecuperacaoSenhaService(
            RecuperacaoSenhaRepository recuperacaoRepository,
            UsuarioRepository usuarioRepository,
            PasswordEncoder passwordEncoder,
            EmailService emailService) {

        this.recuperacaoRepository = recuperacaoRepository;
        this.usuarioRepository = usuarioRepository;
        this.passwordEncoder = passwordEncoder;
        this.emailService = emailService;
    }

    /**
     * Solicita um código de recuperação.
     * A resposta pública não revela se o e-mail está cadastrado.
     */
    @Transactional
    public void solicitar(SolicitarRecuperacaoSenhaRequest request) {

        String email = normalizarEmail(request.email());

        Usuario usuario = usuarioRepository
                .findByEmailIgnoreCase(email)
                .filter(u -> Boolean.TRUE.equals(u.getAtivo()))
                .orElse(null);

        if (usuario == null) {
            return;
        }

        OffsetDateTime agora = OffsetDateTime.now(ZoneOffset.UTC);

        var ultimaRecuperacao =
                recuperacaoRepository
                        .findFirstByUsuario_IdOrderByCriadoEmDesc(
                                usuario.getId()
                        );

        // Impede solicitações repetidas em intervalos muito curtos.
        if (ultimaRecuperacao.isPresent()
                && ultimaRecuperacao.get().getCriadoEm()
                .isAfter(agora.minusSeconds(
                        INTERVALO_SOLICITACAO_SEGUNDOS
                ))) {
            return;
        }

        // Invalida eventual código anterior ainda pendente.
        ultimaRecuperacao
                .filter(r -> r.getUtilizadoEm() == null)
                .ifPresent(RecuperacaoSenha::marcarComoUtilizada);

        String codigo = gerarCodigo();

        String codigoHash = passwordEncoder.encode(codigo);

        RecuperacaoSenha recuperacao = new RecuperacaoSenha(
                usuario,
                codigoHash,
                agora.plusMinutes(VALIDADE_MINUTOS)
        );

        recuperacaoRepository.save(recuperacao);

        enviarCodigo(usuario, codigo);
    }

    /**
     * Valida o código e altera a senha.
     *
     * Retorna false quando o e-mail/código não é válido,
     * quando expirou ou quando o limite de tentativas foi atingido.
     */
    @Transactional
    public boolean redefinir(RedefinirSenhaRequest request) {

        String email = normalizarEmail(request.email());

        Usuario usuario = usuarioRepository
                .findByEmailIgnoreCase(email)
                .filter(u -> Boolean.TRUE.equals(u.getAtivo()))
                .orElse(null);

        if (usuario == null) {
            return false;
        }

        var recuperacaoOpcional =
                recuperacaoRepository
                        .findFirstByUsuario_IdAndUtilizadoEmIsNullOrderByCriadoEmDesc(
                                usuario.getId()
                        );

        if (recuperacaoOpcional.isEmpty()) {
            return false;
        }

        RecuperacaoSenha recuperacao = recuperacaoOpcional.get();

        OffsetDateTime agora = OffsetDateTime.now(ZoneOffset.UTC);

        // Código expirado.
        if (!recuperacao.getExpiraEm().isAfter(agora)) {
            recuperacao.marcarComoUtilizada();
            return false;
        }

        // Limite de tentativas atingido.
        if (recuperacao.getTentativas() >= MAX_TENTATIVAS) {
            recuperacao.marcarComoUtilizada();
            return false;
        }

        // Código incorreto.
        if (!passwordEncoder.matches(
                request.codigo(),
                recuperacao.getCodigoHash())) {

            recuperacao.registrarTentativa();

            if (recuperacao.getTentativas() >= MAX_TENTATIVAS) {
                recuperacao.marcarComoUtilizada();
            }

            return false;
        }

        // BCrypt limita a senha a 72 bytes.
        if (request.novaSenha()
                .getBytes(StandardCharsets.UTF_8).length > 72) {

            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "A senha ultrapassa o limite permitido pelo BCrypt."
            );
        }

        // Atualiza a senha utilizando BCrypt.
        usuario.setSenhaHash(
                passwordEncoder.encode(request.novaSenha())
        );

        // Invalida imediatamente o código utilizado.
        recuperacao.marcarComoUtilizada();

        return true;
    }

    private String gerarCodigo() {
        int numero = secureRandom.nextInt(1_000_000);

        return String.format(Locale.ROOT, "%06d", numero);
    }

    private void enviarCodigo(Usuario usuario, String codigo) {

        String assunto = "Recuperação de senha - ConectaObra";

        String mensagem = """
                Olá, %s!

                Recebemos uma solicitação para redefinir a senha
                da sua conta no ConectaObra.

                Seu código de recuperação é:

                %s

                Este código é válido por 10 minutos.

                Você poderá utilizá-lo apenas uma vez.

                Caso não tenha solicitado esta recuperação,
                ignore esta mensagem.

                Atenciosamente,
                Equipe ConectaObra
                """.formatted(usuario.getNome(), codigo);

        emailService.enviarEmail(
                usuario.getEmail(),
                assunto,
                mensagem
        );
    }

    private String normalizarEmail(String email) {
        return email.trim().toLowerCase(Locale.ROOT);
    }
}