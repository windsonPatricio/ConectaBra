package br.com.conectaobra.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record ModeracaoAvaliacaoRequest(

        @NotNull(message = "Informe a visibilidade.")
        Boolean visivel,

        @NotBlank(message = "Informe o motivo da moderação.")
        @Size(max = 1000, message = "O motivo deve ter no máximo 1000 caracteres.")
        String motivo

) {
}