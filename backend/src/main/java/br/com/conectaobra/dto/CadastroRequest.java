
package br.com.conectaobra.dto;

import br.com.conectaobra.domain.enums.TipoUsuario;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record CadastroRequest(

    @NotBlank(message = "O nome é obrigatório.")
    @Size(max = 120)
    String nome,

    @NotBlank(message = "O e-mail é obrigatório.")
    @Email(message = "Informe um e-mail válido.")
    @Size(max = 254)
    String email,

    @NotBlank(message = "O telefone é obrigatório.")
    @Size(max = 20)
    String telefone,

    @NotBlank(message = "A senha é obrigatória.")
    @Size(min = 8, max = 72)
    String senha,

    @NotNull(message = "Informe o tipo de conta.")
    TipoUsuario tipo

) {}
