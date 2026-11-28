package br.com.conectaobra.domain.entity;

import jakarta.persistence.*;

import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.UUID;

@Entity
@Table(name = "avaliacoes")
public class Avaliacao {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(
            name = "solicitacao_id",
            nullable = false,
            unique = true
    )
    private SolicitacaoServico solicitacao;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "cliente_id", nullable = false)
    private Usuario cliente;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "profissional_id", nullable = false)
    private PerfilProfissional profissional;

    @Column(nullable = false)
    private Short nota;

    @Column(columnDefinition = "TEXT")
    private String comentario;

    @Column(nullable = false)
    private Boolean visivel = true;

    @Column(name = "criada_em", nullable = false, updatable = false)
    private OffsetDateTime criadaEm;

    protected Avaliacao() {
    }

    public Avaliacao(
            SolicitacaoServico solicitacao,
            Usuario cliente,
            PerfilProfissional profissional,
            Short nota,
            String comentario
    ) {
        this.solicitacao = solicitacao;
        this.cliente = cliente;
        this.profissional = profissional;
        this.nota = nota;
        this.comentario = comentario;
        this.visivel = true;
    }

    @PrePersist
    protected void aoCriar() {
        this.criadaEm = OffsetDateTime.now(ZoneOffset.UTC);
    }

    public UUID getId() {
        return id;
    }

    public SolicitacaoServico getSolicitacao() {
        return solicitacao;
    }

    public Usuario getCliente() {
        return cliente;
    }

    public PerfilProfissional getProfissional() {
        return profissional;
    }

    public Short getNota() {
        return nota;
    }

    public String getComentario() {
        return comentario;
    }

    public Boolean getVisivel() {
        return visivel;
    }

    public OffsetDateTime getCriadaEm() {
        return criadaEm;
    }

    public void setVisivel(Boolean visivel) {
        this.visivel = visivel;
    }
}