package br.com.conectaobra.dto;

import java.util.UUID;

public record CategoriaProfissionalResponse(
        UUID id,
        String nome
) {
}