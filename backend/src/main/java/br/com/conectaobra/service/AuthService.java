
package br.com.conectaobra.service;

import br.com.conectaobra.domain.entity.Usuario;
import br.com.conectaobra.domain.entity.PerfilProfissional;
import br.com.conectaobra.domain.enums.TipoUsuario;
import br.com.conectaobra.dto.*;
import br.com.conectaobra.exception.*;

import br.com.conectaobra.repository.UsuarioRepository;
import br.com.conectaobra.repository.PerfilProfissionalRepository;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.oauth2.jose.jws.MacAlgorithm;
import org.springframework.security.oauth2.jwt.*;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.util.List;
import java.util.Locale;
import java.util.UUID;

@Service
public class AuthService {

    private final UsuarioRepository usuarioRepository;
    private final PerfilProfissionalRepository perfilRepository;
    private final PasswordEncoder passwordEncoder;
    private final JwtEncoder jwtEncoder;
    private final long expiracaoToken;

    public AuthService(
            UsuarioRepository usuarioRepository,
            PerfilProfissionalRepository perfilRepository,
            PasswordEncoder passwordEncoder,
            JwtEncoder jwtEncoder,
            @Value("${app.jwt.access-token-expiration}")
            long expiracaoToken) {

        this.usuarioRepository = usuarioRepository;
        this.perfilRepository = perfilRepository;
        this.passwordEncoder = passwordEncoder;
        this.jwtEncoder = jwtEncoder;
        this.expiracaoToken = expiracaoToken;
    }

    @Transactional
    public AuthTokenResponse cadastrar(CadastroRequest request) {

        if (request.tipo() == TipoUsuario.ADMIN) {
            throw new IllegalArgumentException(
                    "O cadastro público não permite criar administradores."
            );
        }

        String email = normalizarEmail(request.email());

        if (usuarioRepository.existsByEmailIgnoreCase(email)) {
            throw new EmailJaCadastradoException();
        }

        if (request.senha().getBytes(StandardCharsets.UTF_8).length > 72) {
            throw new IllegalArgumentException(
                    "A senha ultrapassa o limite permitido pelo BCrypt."
            );
        }

        String senhaHash = passwordEncoder.encode(request.senha());

        Usuario usuario = new Usuario(
                request.nome().trim(),
                email,
                request.telefone().trim(),
                senhaHash,
                request.tipo()
        );

        usuario = usuarioRepository.save(usuario);

        // Profissionais recebem um perfil inicialmente pendente.
        if (request.tipo() == TipoUsuario.PROFISSIONAL) {
            perfilRepository.save(new PerfilProfissional(usuario));
        }

        return gerarToken(usuario);
    }

    @Transactional(readOnly = true)
    public AuthTokenResponse login(LoginRequest request) {

        String email = normalizarEmail(request.email());

        Usuario usuario = usuarioRepository
                .findByEmailIgnoreCase(email)
                .orElseThrow(CredenciaisInvalidasException::new);

        if (!Boolean.TRUE.equals(usuario.getAtivo())
                || !passwordEncoder.matches(
                        request.senha(),
                        usuario.getSenhaHash())) {

            throw new CredenciaisInvalidasException();
        }

        return gerarToken(usuario);
    }

    @Transactional(readOnly = true)
    public UsuarioResponse obterUsuario(UUID id) {

        Usuario usuario = usuarioRepository.findById(id)
                .filter(u -> Boolean.TRUE.equals(u.getAtivo()))
                .orElseThrow(CredenciaisInvalidasException::new);

        return new UsuarioResponse(
                usuario.getId(),
                usuario.getNome(),
                usuario.getEmail(),
                usuario.getTelefone(),
                usuario.getTipo(),
                usuario.getAtivo()
        );
    }

    private AuthTokenResponse gerarToken(Usuario usuario) {

        Instant agora = Instant.now();

        JwtClaimsSet claims = JwtClaimsSet.builder()
                .issuer("conectaobra-api")
                .issuedAt(agora)
                .expiresAt(agora.plusMillis(expiracaoToken))
                .subject(usuario.getId().toString())
                .claim("email", usuario.getEmail())
                .claim("roles", List.of(usuario.getTipo().name()))
                .build();

        JwsHeader header = JwsHeader
                .with(MacAlgorithm.HS256)
                .build();

        String token = jwtEncoder.encode(
                JwtEncoderParameters.from(header, claims)
        ).getTokenValue();

        return new AuthTokenResponse(
                token,
                "Bearer",
                expiracaoToken / 1000
        );
    }

    private String normalizarEmail(String email) {
        return email.trim().toLowerCase(Locale.ROOT);
    }
}
