package br.com.conectaobra.dto;

import br.com.conectaobra.domain.enums.SituacaoProfissional;

import java.util.List;
import java.util.UUID;

public record PerfilProfissionalResponse(

        UUID id,

        String nome,

        String descricao,

        String whatsappE164,

        String municipio,

        String uf,

        String fotoUrl,

        SituacaoProfissional situacao,

        List<CategoriaProfissionalResponse> categorias

) {
}