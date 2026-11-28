package br.com.conectaobra.dto;

import java.util.List;
import java.util.UUID;

public record AtualizarPerfilProfissionalRequest(

        String descricao,

        String whatsappE164,

        String municipio,

        String uf,

        String fotoUrl,

        List<UUID> categoriasIds

) {
}