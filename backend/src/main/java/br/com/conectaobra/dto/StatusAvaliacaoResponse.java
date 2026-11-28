package br.com.conectaobra.dto;

public record StatusAvaliacaoResponse(
        boolean avaliada,
        AvaliacaoResponse avaliacao
) {
}