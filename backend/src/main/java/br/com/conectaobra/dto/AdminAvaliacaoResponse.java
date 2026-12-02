package br.com.conectaobra.dto;

import java.time.OffsetDateTime;
import java.util.UUID;

public record AdminAvaliacaoResponse(
        UUID id,
        UUID solicitacaoId,
        UUID clienteId,
        String clienteNome,
        UUID profissionalId,
        String profissionalNome,
        Short nota,
        String comentario,
        Boolean visivel,
        OffsetDateTime criadaEm
) {
}