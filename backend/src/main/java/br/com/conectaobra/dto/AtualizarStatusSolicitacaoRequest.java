package br.com.conectaobra.dto;

import br.com.conectaobra.domain.enums.StatusSolicitacao;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record AtualizarStatusSolicitacaoRequest(

        @NotNull(message = "Informe o novo status.")
        StatusSolicitacao status,

        @Size(max = 1000, message = "O motivo deve ter no máximo 1000 caracteres.")
        String motivo

) {
}