package br.com.conectaobra.dto;

import java.time.OffsetDateTime;
import java.util.UUID;

public record HistoricoModeracaoAvaliacaoResponse(
        UUID id,
        UUID avaliacaoId,
        UUID administradorId,
        String administradorNome,
        Boolean visibilidadeAnterior,
        Boolean visibilidadeNova,
        String motivo,
        OffsetDateTime criadoEm
) {
}