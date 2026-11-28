package br.com.conectaobra.domain.entity;

import br.com.conectaobra.domain.enums.TipoNotificacao;
import jakarta.persistence.*;

import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.UUID;

@Entity
@Table(name = "notificacoes")
public class Notificacao {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "destinatario_id", nullable = false)
    private Usuario destinatario;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "solicitacao_id", nullable = false)
    private SolicitacaoServico solicitacao;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 40)
    private TipoNotificacao tipo;

    @Column(nullable = false, length = 120)
    private String titulo;

    @Column(nullable = false, columnDefinition = "TEXT")
    private String mensagem;

    @Column(nullable = false)
    private Boolean lida = false;

    @Column(name = "criada_em", nullable = false, updatable = false)
    private OffsetDateTime criadaEm;

    @Column(name = "lida_em")
    private OffsetDateTime lidaEm;

    protected Notificacao() {
    }

    public Notificacao(
            Usuario destinatario,
            SolicitacaoServico solicitacao,
            TipoNotificacao tipo,
            String titulo,
            String mensagem
    ) {
        this.destinatario = destinatario;
        this.solicitacao = solicitacao;
        this.tipo = tipo;
        this.titulo = titulo;
        this.mensagem = mensagem;
        this.lida = false;
    }

    @PrePersist
    protected void aoCriar() {
        this.criadaEm = OffsetDateTime.now(ZoneOffset.UTC);

        if (this.lida == null) {
            this.lida = false;
        }
    }

    public void marcarComoLida() {
        if (!Boolean.TRUE.equals(this.lida)) {
            this.lida = true;
            this.lidaEm = OffsetDateTime.now(ZoneOffset.UTC);
        }
    }

    public UUID getId() {
        return id;
    }

    public Usuario getDestinatario() {
        return destinatario;
    }

    public SolicitacaoServico getSolicitacao() {
        return solicitacao;
    }

    public TipoNotificacao getTipo() {
        return tipo;
    }

    public String getTitulo() {
        return titulo;
    }

    public String getMensagem() {
        return mensagem;
    }

    public Boolean getLida() {
        return lida;
    }

    public OffsetDateTime getCriadaEm() {
        return criadaEm;
    }

    public OffsetDateTime getLidaEm() {
        return lidaEm;
    }
}