package br.com.conectaobra.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.util.UUID;

public record CriarSolicitacaoRequest(

        @NotNull(message = "Informe o profissional.")
        UUID profissionalId,

        @NotNull(message = "Informe a categoria do serviço.")
        UUID categoriaId,

        @NotBlank(message = "A descrição do serviço é obrigatória.")
        @Size(max = 5000, message = "A descrição deve ter no máximo 5000 caracteres.")
        String descricao,

        @NotBlank(message = "Informe o local do serviço.")
        @Size(max = 1000, message = "O local deve ter no máximo 1000 caracteres.")
        String localServico

) {
}