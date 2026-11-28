package br.com.conectaobra.dto;

import br.com.conectaobra.domain.enums.StatusSolicitacao;

import java.time.OffsetDateTime;
import java.util.UUID;

public record SolicitacaoResponse(

        UUID id,

        UUID clienteId,
        String clienteNome,

        UUID profissionalId,
        String profissionalNome,

        UUID categoriaId,
        String categoriaNome,

        String descricao,
        String localServico,

        StatusSolicitacao status,

        OffsetDateTime criadaEm,
        OffsetDateTime atualizadaEm

) {
}