
CREATE TABLE historico_moderacao_avaliacoes (
    id UUID PRIMARY KEY,

    avaliacao_id UUID NOT NULL,
    administrador_id UUID NOT NULL,

    visibilidade_anterior BOOLEAN NOT NULL,
    visibilidade_nova BOOLEAN NOT NULL,

    motivo TEXT NOT NULL,

    criado_em TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_historico_moderacao_avaliacao
        FOREIGN KEY (avaliacao_id)
        REFERENCES avaliacoes(id),

    CONSTRAINT fk_historico_moderacao_administrador
        FOREIGN KEY (administrador_id)
        REFERENCES usuarios(id),

    CONSTRAINT ck_historico_moderacao_mudanca
        CHECK (visibilidade_anterior <> visibilidade_nova),

    CONSTRAINT ck_historico_moderacao_motivo
        CHECK (LENGTH(TRIM(motivo)) > 0)
);

CREATE INDEX idx_historico_moderacao_avaliacao
    ON historico_moderacao_avaliacoes (avaliacao_id, criado_em DESC);
