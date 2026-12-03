
package br.com.conectaobra.domain.entity;

import jakarta.persistence.*;

import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.UUID;

@Entity
@Table(name = "recuperacoes_senha")
public class RecuperacaoSenha {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "usuario_id", nullable = false)
    private Usuario usuario;

    @Column(name = "codigo_hash", nullable = false, length = 100)
    private String codigoHash;

    @Column(name = "criado_em", nullable = false, updatable = false)
    private OffsetDateTime criadoEm;

    @Column(name = "expira_em", nullable = false)
    private OffsetDateTime expiraEm;

    @Column(name = "utilizado_em")
    private OffsetDateTime utilizadoEm;

    @Column(nullable = false)
    private Short tentativas = 0;

    protected RecuperacaoSenha() {
    }

    public RecuperacaoSenha(
            Usuario usuario,
            String codigoHash,
            OffsetDateTime expiraEm) {

        this.usuario = usuario;
        this.codigoHash = codigoHash;
        this.expiraEm = expiraEm;
        this.tentativas = 0;
    }

    @PrePersist
    protected void aoCriar() {
        if (this.criadoEm == null) {
            this.criadoEm = OffsetDateTime.now(ZoneOffset.UTC);
        }

        if (this.tentativas == null) {
            this.tentativas = 0;
        }
    }

    public void registrarTentativa() {
        if (this.tentativas < 5) {
            this.tentativas++;
        }
    }

    public void marcarComoUtilizada() {
        this.utilizadoEm = OffsetDateTime.now(ZoneOffset.UTC);
    }

    public UUID getId() {
        return id;
    }

    public Usuario getUsuario() {
        return usuario;
    }

    public String getCodigoHash() {
        return codigoHash;
    }

    public OffsetDateTime getCriadoEm() {
        return criadoEm;
    }

    public OffsetDateTime getExpiraEm() {
        return expiraEm;
    }

    public OffsetDateTime getUtilizadoEm() {
        return utilizadoEm;
    }

    public Short getTentativas() {
        return tentativas;
    }
}
