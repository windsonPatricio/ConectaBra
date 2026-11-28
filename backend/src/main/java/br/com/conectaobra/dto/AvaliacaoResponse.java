package br.com.conectaobra.dto;

import java.time.OffsetDateTime;
import java.util.UUID;

public record AvaliacaoResponse(
        UUID id,
        UUID solicitacaoId,
        Short nota,
        String comentario,
        OffsetDateTime criadaEm
) {
}