package br.com.conectaobra.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record CancelarSolicitacaoRequest(

        @NotBlank(message = "Informe o motivo do cancelamento.")

        @Size(
                max = 1000,
                message = "O motivo deve ter no máximo 1000 caracteres."
        )
        String motivo

) {
}