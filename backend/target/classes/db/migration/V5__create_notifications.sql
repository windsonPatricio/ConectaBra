-- =====================================================
-- V5: Sistema de notificações do ConectaObra
-- =====================================================

CREATE TABLE notificacoes (

    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    destinatario_id UUID NOT NULL,

    solicitacao_id UUID NOT NULL,

    tipo VARCHAR(40) NOT NULL,

    titulo VARCHAR(120) NOT NULL,

    mensagem TEXT NOT NULL,

    lida BOOLEAN NOT NULL DEFAULT FALSE,

    criada_em TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    lida_em TIMESTAMPTZ,

    CONSTRAINT fk_notificacao_destinatario
        FOREIGN KEY (destinatario_id)
        REFERENCES usuarios(id),

    CONSTRAINT fk_notificacao_solicitacao
        FOREIGN KEY (solicitacao_id)
        REFERENCES solicitacoes_servico(id),

    CONSTRAINT ck_notificacao_tipo CHECK (
        tipo IN (
            'NOVA_SOLICITACAO',
            'SOLICITACAO_ACEITA',
            'SOLICITACAO_RECUSADA',
            'NEGOCIACAO_INICIADA',
            'EXECUCAO_INICIADA',
            'SERVICO_FINALIZADO',
            'CONCLUSAO_CONFIRMADA',
            'SOLICITACAO_CANCELADA'
        )
    )
);

-- Índice para listar notificações mais recentes do usuário.
CREATE INDEX idx_notificacao_destinatario_data
    ON notificacoes (destinatario_id, criada_em DESC);

-- Índice para localizar notificações não lidas.
CREATE INDEX idx_notificacao_nao_lidas
    ON notificacoes (destinatario_id, criada_em DESC)
    WHERE lida = FALSE;