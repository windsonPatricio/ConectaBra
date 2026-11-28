package br.com.conectaobra.dto;

import java.time.OffsetDateTime;
import java.util.UUID;

public record AnexoSolicitacaoResponse(

        UUID id,

        String tipoMime,

        UUID enviadoPorId,
        String enviadoPorNome,

        OffsetDateTime criadoEm,

        String urlDownload

) {
}