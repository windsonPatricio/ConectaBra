package br.com.conectaobra.dto;

import br.com.conectaobra.domain.enums.SituacaoProfissional;

import java.time.OffsetDateTime;
import java.util.UUID;

public record AdminProfissionalResponse(
        UUID id,
        UUID usuarioId,
        String nome,
        String email,
        String descricao,
        String whatsappE164,
        String municipio,
        String uf,
        String fotoUrl,
        SituacaoProfissional situacao,
        OffsetDateTime criadoEm
) {
}