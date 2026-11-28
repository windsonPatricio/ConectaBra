package br.com.conectaobra.dto;

import org.springframework.data.domain.Page;

public record ResumoAvaliacoesResponse(
        Double media,
        long totalAvaliacoes,
        Page<AvaliacaoResponse> avaliacoes
) {
}