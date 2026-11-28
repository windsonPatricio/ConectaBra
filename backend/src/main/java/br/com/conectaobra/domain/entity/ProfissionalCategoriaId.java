package br.com.conectaobra.domain.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Embeddable;

import java.io.Serializable;
import java.util.Objects;
import java.util.UUID;

@Embeddable
public class ProfissionalCategoriaId implements Serializable {

    private static final long serialVersionUID = 1L;

    @Column(name = "profissional_id")
    private UUID profissionalId;

    @Column(name = "categoria_id")
    private UUID categoriaId;

    protected ProfissionalCategoriaId() {
    }

    public UUID getProfissionalId() {
        return profissionalId;
    }

    public UUID getCategoriaId() {
        return categoriaId;
    }

    @Override
    public boolean equals(Object objeto) {
        if (this == objeto) return true;

        if (!(objeto instanceof ProfissionalCategoriaId that)) {
            return false;
        }

        return Objects.equals(profissionalId, that.profissionalId)
                && Objects.equals(categoriaId, that.categoriaId);
    }

    @Override
    public int hashCode() {
        return Objects.hash(profissionalId, categoriaId);
    }
}