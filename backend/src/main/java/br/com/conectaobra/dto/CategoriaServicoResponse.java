package br.com.conectaobra.dto;

import java.util.UUID;

public record CategoriaServicoResponse(
        UUID id,
        String nome,
        String descricao,
        Boolean ativa
) {
}