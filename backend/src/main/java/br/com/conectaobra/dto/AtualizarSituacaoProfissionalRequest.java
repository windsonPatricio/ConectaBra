
package br.com.conectaobra.dto;

import br.com.conectaobra.domain.enums.SituacaoProfissional;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record AtualizarSituacaoProfissionalRequest(

        @NotNull(message = "Informe a situação do profissional.")
        SituacaoProfissional situacao,

        @Size(max = 1000, message = "O motivo deve ter no máximo 1000 caracteres.")
        String motivo

) {
}
