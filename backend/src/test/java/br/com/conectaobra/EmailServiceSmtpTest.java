
package br.com.conectaobra;

import br.com.conectaobra.service.EmailService;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.mail.javamail.JavaMailSenderImpl;

import java.util.Properties;
import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertTrue;

class EmailServiceSmtpTest {

    @Test
    @EnabledIfEnvironmentVariable(
            named = "RUN_EMAIL_SMTP_TEST",
            matches = "true"
    )
    void deveEnviarEmailPeloGmail() {

        String remetente = System.getenv("MAIL_USERNAME");
        String senha = System.getenv("MAIL_PASSWORD");
        String destinatario = System.getenv("TEST_EMAIL_DESTINATARIO");

        assertTrue(
                remetente != null && !remetente.isBlank(),
                "Informe MAIL_USERNAME."
        );

        assertTrue(
                senha != null && !senha.isBlank(),
                "Informe MAIL_PASSWORD."
        );

        assertTrue(
                destinatario != null && !destinatario.isBlank(),
                "Informe TEST_EMAIL_DESTINATARIO."
        );

        JavaMailSenderImpl mailSender = new JavaMailSenderImpl();

        mailSender.setHost("smtp.gmail.com");
        mailSender.setPort(587);
        mailSender.setUsername(remetente);
        mailSender.setPassword(senha);
        mailSender.setDefaultEncoding("UTF-8");

        Properties propriedades = mailSender.getJavaMailProperties();

        propriedades.put("mail.smtp.auth", "true");
        propriedades.put("mail.smtp.starttls.enable", "true");
        propriedades.put("mail.smtp.starttls.required", "true");
        propriedades.put("mail.smtp.connectiontimeout", "5000");
        propriedades.put("mail.smtp.timeout", "5000");
        propriedades.put("mail.smtp.writetimeout", "5000");

        EmailService emailService = new EmailService(
                mailSender,
                remetente
        );

        assertDoesNotThrow(() ->
                emailService.enviarEmail(
                        destinatario,
                        "Teste de envio - ConectaObra",
                        """
                        Olá!

                        Este é um teste de envio de e-mail do ConectaObra.

                        A integração SMTP com o Gmail foi validada.

                        Atenciosamente,
                        Equipe ConectaObra
                        """
                )
        );
    }
}
