
package br.com.conectaobra.dto;

import br.com.conectaobra.domain.enums.SituacaoProfissional;

import java.time.OffsetDateTime;
import java.util.UUID;

public record HistoricoSituacaoProfissionalResponse(

        UUID id,

        UUID perfilProfissionalId,

        SituacaoProfissional situacaoAnterior,

        SituacaoProfissional situacaoNova,

        UUID administradorId,

        String administradorNome,

        String motivo,

        OffsetDateTime criadoEm

) {
}
