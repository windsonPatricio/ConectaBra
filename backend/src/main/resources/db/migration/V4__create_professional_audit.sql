-- =============================================
-- CONECTAOBRA
-- V4 - Auditoria de situação profissional
-- =============================================

CREATE TABLE historico_situacao_profissional (

    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    perfil_profissional_id UUID NOT NULL,

    situacao_anterior VARCHAR(20) NOT NULL,

    situacao_nova VARCHAR(20) NOT NULL,

    administrador_id UUID NOT NULL,

    motivo TEXT,

    criado_em TIMESTAMPTZ NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_hsp_perfil
        FOREIGN KEY (perfil_profissional_id)
        REFERENCES perfis_profissionais(id),

    CONSTRAINT fk_hsp_administrador
        FOREIGN KEY (administrador_id)
        REFERENCES usuarios(id),

    CONSTRAINT ck_hsp_situacao_anterior
        CHECK (
            situacao_anterior IN (
                'PENDENTE',
                'ATIVO',
                'SUSPENSO'
            )
        ),

    CONSTRAINT ck_hsp_situacao_nova
        CHECK (
            situacao_nova IN (
                'ATIVO',
                'SUSPENSO'
            )
        ),

    CONSTRAINT ck_hsp_situacoes_diferentes
        CHECK (situacao_anterior <> situacao_nova)
);

CREATE INDEX idx_hsp_perfil_data
    ON historico_situacao_profissional (
        perfil_profissional_id,
        criado_em DESC
    );

CREATE INDEX idx_hsp_administrador_data
    ON historico_situacao_profissional (
        administrador_id,
        criado_em DESC
    );