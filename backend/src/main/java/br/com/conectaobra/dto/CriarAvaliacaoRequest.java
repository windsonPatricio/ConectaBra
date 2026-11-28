package br.com.conectaobra.dto;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record CriarAvaliacaoRequest(

        @NotNull(message = "Informe uma nota.")
        @Min(value = 1, message = "A nota mínima é 1.")
        @Max(value = 5, message = "A nota máxima é 5.")
        Short nota,

        @Size(max = 2000, message = "O comentário deve ter no máximo 2000 caracteres.")
        String comentario

) {
}