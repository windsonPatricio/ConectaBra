package br.com.conectaobra.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

public record RedefinirSenhaRequest(

        @NotBlank(message = "Informe o e-mail.")
        @Email(message = "Informe um e-mail válido.")
        @Size(max = 254)
        String email,

        @NotBlank(message = "Informe o código recebido.")
        @Pattern(
                regexp = "\\d{6}",
                message = "O código deve conter 6 dígitos."
        )
        String codigo,

        @NotBlank(message = "Informe a nova senha.")
        @Size(min = 8, max = 72)
        String novaSenha

) {}