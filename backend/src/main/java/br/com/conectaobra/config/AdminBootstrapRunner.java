
package br.com.conectaobra.config;

import br.com.conectaobra.domain.entity.Usuario;
import br.com.conectaobra.domain.enums.TipoUsuario;
import br.com.conectaobra.repository.UsuarioRepository;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;

import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.nio.charset.StandardCharsets;
import java.util.Locale;

@Component
@ConditionalOnProperty(
    prefix = "app.admin.bootstrap",
    name = "enabled",
    havingValue = "true"
)
public class AdminBootstrapRunner implements ApplicationRunner {

    private static final Logger log =
            LoggerFactory.getLogger(AdminBootstrapRunner.class);

    private final UsuarioRepository repository;
    private final PasswordEncoder passwordEncoder;

    private final String nome;
    private final String email;
    private final String telefone;
    private final String senha;

    public AdminBootstrapRunner(
            UsuarioRepository repository,
            PasswordEncoder passwordEncoder,
            @Value("${admin.bootstrap.name}") String nome,
            @Value("${admin.bootstrap.email}") String email,
            @Value("${admin.bootstrap.phone}") String telefone,
            @Value("${admin.bootstrap.password}") String senha) {

        this.repository = repository;
        this.passwordEncoder = passwordEncoder;
        this.nome = nome;
        this.email = email;
        this.telefone = telefone;
        this.senha = senha;
    }

    @Override
    @Transactional
    public void run(ApplicationArguments args) {

        if (repository.countByTipo(TipoUsuario.ADMIN) > 0) {
            log.info("Já existe um administrador. Bootstrap ignorado.");
            return;
        }

        validarDados();

        String emailNormalizado =
                email.trim().toLowerCase(Locale.ROOT);

        if (repository.existsByEmailIgnoreCase(emailNormalizado)) {
            throw new IllegalStateException(
                "Este e-mail já pertence a outra conta. "
                + "O bootstrap não promove contas existentes."
            );
        }

        String senhaHash = passwordEncoder.encode(senha);

        Usuario administrador = new Usuario(
                nome.trim(),
                emailNormalizado,
                telefone.trim(),
                senhaHash,
                TipoUsuario.ADMIN
        );

        Usuario salvo = repository.save(administrador);

        log.info(
            "Administrador inicial criado com sucesso. ID: {}",
            salvo.getId()
        );
    }

    private void validarDados() {

        if (nome == null || nome.isBlank()
                || email == null || email.isBlank()
                || telefone == null || telefone.isBlank()
                || senha == null || senha.isBlank()) {

            throw new IllegalStateException(
                    "Dados obrigatórios do administrador não informados."
            );
        }

        int tamanhoSenha = senha.getBytes(
                StandardCharsets.UTF_8
        ).length;

        if (tamanhoSenha < 12 || tamanhoSenha > 72) {
            throw new IllegalStateException(
                "A senha administrativa deve ter entre 12 e 72 bytes."
            );
        }
    }
}
