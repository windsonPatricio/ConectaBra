
package br.com.conectaobra.domain.entity;

import br.com.conectaobra.domain.enums.SituacaoProfissional;

import jakarta.persistence.*;

import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.UUID;

@Entity
@Table(name = "historico_situacao_profissional")
public class HistoricoSituacaoProfissional {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "perfil_profissional_id", nullable = false)
    private PerfilProfissional perfilProfissional;

    @Enumerated(EnumType.STRING)
    @Column(name = "situacao_anterior", nullable = false, length = 20)
    private SituacaoProfissional situacaoAnterior;

    @Enumerated(EnumType.STRING)
    @Column(name = "situacao_nova", nullable = false, length = 20)
    private SituacaoProfissional situacaoNova;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "administrador_id", nullable = false)
    private Usuario administrador;

    @Column(columnDefinition = "TEXT")
    private String motivo;

    @Column(name = "criado_em", nullable = false, updatable = false)
    private OffsetDateTime criadoEm;

    protected HistoricoSituacaoProfissional() {
    }

    public HistoricoSituacaoProfissional(
            PerfilProfissional perfilProfissional,
            SituacaoProfissional situacaoAnterior,
            SituacaoProfissional situacaoNova,
            Usuario administrador,
            String motivo) {

        this.perfilProfissional = perfilProfissional;
        this.situacaoAnterior = situacaoAnterior;
        this.situacaoNova = situacaoNova;
        this.administrador = administrador;
        this.motivo = motivo;
    }

    @PrePersist
    protected void aoCriar() {
        this.criadoEm = OffsetDateTime.now(ZoneOffset.UTC);
    }

    public UUID getId() {
        return id;
    }

    public PerfilProfissional getPerfilProfissional() {
        return perfilProfissional;
    }

    public SituacaoProfissional getSituacaoAnterior() {
        return situacaoAnterior;
    }

    public SituacaoProfissional getSituacaoNova() {
        return situacaoNova;
    }

    public Usuario getAdministrador() {
        return administrador;
    }

    public String getMotivo() {
        return motivo;
    }

    public OffsetDateTime getCriadoEm() {
        return criadoEm;
    }
}
