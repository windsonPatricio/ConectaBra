package br.com.conectaobra.dto;

import br.com.conectaobra.domain.enums.StatusSolicitacao;

import java.time.OffsetDateTime;
import java.util.UUID;

public record HistoricoSolicitacaoResponse(

        UUID id,

        StatusSolicitacao statusAnterior,
        StatusSolicitacao statusNovo,

        UUID atorId,
        String atorNome,

        String motivo,

        OffsetDateTime criadoEm

) {
}