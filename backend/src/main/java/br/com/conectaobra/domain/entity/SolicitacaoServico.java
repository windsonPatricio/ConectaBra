package br.com.conectaobra.domain.entity;

import br.com.conectaobra.domain.enums.StatusSolicitacao;
import jakarta.persistence.*;

import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.UUID;

@Entity
@Table(name = "solicitacoes_servico")
public class SolicitacaoServico {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "cliente_id", nullable = false)
    private Usuario cliente;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "profissional_id", nullable = false)
    private PerfilProfissional profissional;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "categoria_id", nullable = false)
    private CategoriaServico categoria;

    @Column(nullable = false, columnDefinition = "TEXT")
    private String descricao;

    @Column(name = "local_servico", nullable = false, columnDefinition = "TEXT")
    private String localServico;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 32)
    private StatusSolicitacao status = StatusSolicitacao.PENDENTE;

    @Column(name = "motivo_cancelamento", columnDefinition = "TEXT")
    private String motivoCancelamento;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "cancelada_por")
    private Usuario canceladaPor;

    @Column(name = "criada_em", nullable = false, updatable = false)
    private OffsetDateTime criadaEm;

    @Column(name = "atualizada_em", nullable = false)
    private OffsetDateTime atualizadaEm;

    protected SolicitacaoServico() {
    }

    public SolicitacaoServico(
            Usuario cliente,
            PerfilProfissional profissional,
            CategoriaServico categoria,
            String descricao,
            String localServico
    ) {
        this.cliente = cliente;
        this.profissional = profissional;
        this.categoria = categoria;
        this.descricao = descricao;
        this.localServico = localServico;
        this.status = StatusSolicitacao.PENDENTE;
    }

    @PrePersist
    protected void aoCriar() {
        OffsetDateTime agora = OffsetDateTime.now(ZoneOffset.UTC);

        this.criadaEm = agora;
        this.atualizadaEm = agora;
    }

    @PreUpdate
    protected void aoAtualizar() {
        this.atualizadaEm = OffsetDateTime.now(ZoneOffset.UTC);
    }

    public void atualizarStatus(StatusSolicitacao novoStatus) {
        this.status = novoStatus;
    }

    public void registrarCancelamento(Usuario ator, String motivo) {
        this.status = StatusSolicitacao.CANCELADA;
        this.canceladaPor = ator;
        this.motivoCancelamento = motivo;
    }

    public UUID getId() {
        return id;
    }

    public Usuario getCliente() {
        return cliente;
    }

    public PerfilProfissional getProfissional() {
        return profissional;
    }

    public CategoriaServico getCategoria() {
        return categoria;
    }

    public String getDescricao() {
        return descricao;
    }

    public String getLocalServico() {
        return localServico;
    }

    public StatusSolicitacao getStatus() {
        return status;
    }

    public String getMotivoCancelamento() {
        return motivoCancelamento;
    }

    public Usuario getCanceladaPor() {
        return canceladaPor;
    }

    public OffsetDateTime getCriadaEm() {
        return criadaEm;
    }

    public OffsetDateTime getAtualizadaEm() {
        return atualizadaEm;
    }
}