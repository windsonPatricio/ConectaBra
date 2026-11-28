
package br.com.conectaobra.dto;

import br.com.conectaobra.domain.enums.TipoUsuario;
import java.util.UUID;

public record UsuarioResponse(
    UUID id,
    String nome,
    String email,
    String telefone,
    TipoUsuario tipo,
    Boolean ativo
) {}
