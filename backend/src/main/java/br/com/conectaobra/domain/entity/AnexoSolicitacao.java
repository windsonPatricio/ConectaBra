package br.com.conectaobra.domain.entity;

import jakarta.persistence.*;

import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.UUID;

@Entity
@Table(name = "anexos_solicitacao")
public class AnexoSolicitacao {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "solicitacao_id", nullable = false)
    private SolicitacaoServico solicitacao;

    @Column(name = "arquivo_url", nullable = false, columnDefinition = "TEXT")
    private String arquivoUrl;

    @Column(name = "tipo_mime", nullable = false, length = 150)
    private String tipoMime;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "enviado_por", nullable = false)
    private Usuario enviadoPor;

    @Column(name = "criado_em", nullable = false, updatable = false)
    private OffsetDateTime criadoEm;

    protected AnexoSolicitacao() {
    }

    public AnexoSolicitacao(
            SolicitacaoServico solicitacao,
            String arquivoUrl,
            String tipoMime,
            Usuario enviadoPor
    ) {
        this.solicitacao = solicitacao;
        this.arquivoUrl = arquivoUrl;
        this.tipoMime = tipoMime;
        this.enviadoPor = enviadoPor;
    }

    @PrePersist
    protected void aoCriar() {
        this.criadoEm = OffsetDateTime.now(ZoneOffset.UTC);
    }

    public UUID getId() {
        return id;
    }

    public SolicitacaoServico getSolicitacao() {
        return solicitacao;
    }

    public String getArquivoUrl() {
        return arquivoUrl;
    }

    public String getTipoMime() {
        return tipoMime;
    }

    public Usuario getEnviadoPor() {
        return enviadoPor;
    }

    public OffsetDateTime getCriadoEm() {
        return criadoEm;
    }
}