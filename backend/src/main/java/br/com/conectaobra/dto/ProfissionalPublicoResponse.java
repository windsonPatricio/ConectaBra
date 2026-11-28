
package br.com.conectaobra.dto;

import java.util.UUID;

public record ProfissionalPublicoResponse(

        UUID id,
        String nome,
        String descricao,
        String municipio,
        String uf,
        String fotoUrl

) {
}
