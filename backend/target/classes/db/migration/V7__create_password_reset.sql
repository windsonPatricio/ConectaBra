
CREATE TABLE recuperacoes_senha (
    id UUID PRIMARY KEY,
    usuario_id UUID NOT NULL,
    codigo_hash VARCHAR(100) NOT NULL,
    criado_em TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    expira_em TIMESTAMPTZ NOT NULL,
    utilizado_em TIMESTAMPTZ,
    tentativas SMALLINT NOT NULL DEFAULT 0,

    CONSTRAINT fk_recuperacoes_senha_usuario
        FOREIGN KEY (usuario_id)
        REFERENCES usuarios(id)
        ON DELETE CASCADE,

    CONSTRAINT ck_recuperacoes_senha_tentativas
        CHECK (tentativas BETWEEN 0 AND 5),

    CONSTRAINT ck_recuperacoes_senha_expiracao
        CHECK (expira_em > criado_em)
);

CREATE INDEX idx_recuperacoes_senha_usuario
    ON recuperacoes_senha (usuario_id, criado_em DESC);

CREATE INDEX idx_recuperacoes_senha_expiracao
    ON recuperacoes_senha (expira_em)
    WHERE utilizado_em IS NULL;

CREATE UNIQUE INDEX uq_recuperacoes_senha_pendente
    ON recuperacoes_senha (usuario_id)
    WHERE utilizado_em IS NULL;
