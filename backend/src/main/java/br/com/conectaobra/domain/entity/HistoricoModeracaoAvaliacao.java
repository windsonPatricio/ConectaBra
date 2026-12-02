
package br.com.conectaobra.domain.entity;

import jakarta.persistence.*;

import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.UUID;

@Entity
@Table(name = "historico_moderacao_avaliacoes")
public class HistoricoModeracaoAvaliacao {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "avaliacao_id", nullable = false)
    private Avaliacao avaliacao;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "administrador_id", nullable = false)
    private Usuario administrador;

    @Column(name = "visibilidade_anterior", nullable = false)
    private Boolean visibilidadeAnterior;

    @Column(name = "visibilidade_nova", nullable = false)
    private Boolean visibilidadeNova;

    @Column(nullable = false, columnDefinition = "TEXT")
    private String motivo;

    @Column(name = "criado_em", nullable = false, updatable = false)
    private OffsetDateTime criadoEm;

    protected HistoricoModeracaoAvaliacao() {
    }

    public HistoricoModeracaoAvaliacao(
        Avaliacao avaliacao,
        Usuario administrador,
        Boolean visibilidadeAnterior,
        Boolean visibilidadeNova,
        String motivo
    ) {
        this.avaliacao = avaliacao;
        this.administrador = administrador;
        this.visibilidadeAnterior = visibilidadeAnterior;
        this.visibilidadeNova = visibilidadeNova;
        this.motivo = motivo;
    }

    @PrePersist
    protected void aoCriar() {
        this.criadoEm = OffsetDateTime.now(ZoneOffset.UTC);
    }

    public UUID getId() {
        return id;
    }

    public Avaliacao getAvaliacao() {
        return avaliacao;
    }

    public Usuario getAdministrador() {
        return administrador;
    }

    public Boolean getVisibilidadeAnterior() {
        return visibilidadeAnterior;
    }

    public Boolean getVisibilidadeNova() {
        return visibilidadeNova;
    }

    public String getMotivo() {
        return motivo;
    }

    public OffsetDateTime getCriadoEm() {
        return criadoEm;
    }
}
