package br.com.conectaobra.domain.entity;

import jakarta.persistence.*;

@Entity
@Table(name = "profissional_categoria")
public class ProfissionalCategoria {

    @EmbeddedId
    private ProfissionalCategoriaId id =
            new ProfissionalCategoriaId();

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @MapsId("profissionalId")
    @JoinColumn(name = "profissional_id", nullable = false)
    private PerfilProfissional profissional;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @MapsId("categoriaId")
    @JoinColumn(name = "categoria_id", nullable = false)
    private CategoriaServico categoria;

    protected ProfissionalCategoria() {
    }

    public ProfissionalCategoria(
            PerfilProfissional profissional,
            CategoriaServico categoria) {

        this.profissional = profissional;
        this.categoria = categoria;
    }

    public ProfissionalCategoriaId getId() {
        return id;
    }

    public PerfilProfissional getProfissional() {
        return profissional;
    }

    public CategoriaServico getCategoria() {
        return categoria;
    }
}