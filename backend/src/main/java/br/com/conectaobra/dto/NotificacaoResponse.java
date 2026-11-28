package br.com.conectaobra.dto;

import br.com.conectaobra.domain.enums.TipoNotificacao;

import java.time.OffsetDateTime;
import java.util.UUID;

public record NotificacaoResponse(
        UUID id,
        UUID solicitacaoId,
        TipoNotificacao tipo,
        String titulo,
        String mensagem,
        Boolean lida,
        OffsetDateTime criadaEm,
        OffsetDateTime lidaEm
) {
}