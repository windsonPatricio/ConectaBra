-- =============================================
-- CONECTAOBRA
-- V1 - Estrutura inicial do banco de dados
-- =============================================

-- 1. USUARIOS
CREATE TABLE usuarios (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    nome VARCHAR(120) NOT NULL,
    email VARCHAR(254) NOT NULL,
    telefone VARCHAR(20) NOT NULL,
    senha_hash VARCHAR(255) NOT NULL,
    tipo VARCHAR(20) NOT NULL,
    ativo BOOLEAN NOT NULL DEFAULT TRUE,
    criado_em TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    atualizado_em TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT ck_usuarios_tipo
        CHECK (tipo IN ('CLIENTE', 'PROFISSIONAL', 'ADMIN'))
);

CREATE UNIQUE INDEX uk_usuarios_email
    ON usuarios (LOWER(email));


-- 2. PERFIS PROFISSIONAIS
CREATE TABLE perfis_profissionais (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    usuario_id UUID NOT NULL UNIQUE,
    descricao TEXT,
    whatsapp_e164 VARCHAR(16),
    municipio VARCHAR(120),
    uf CHAR(2),
    foto_url TEXT,
    situacao VARCHAR(20) NOT NULL DEFAULT 'PENDENTE',
    criado_em TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    atualizado_em TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_perfil_usuario
        FOREIGN KEY (usuario_id)
        REFERENCES usuarios(id),

    CONSTRAINT ck_perfil_situacao
        CHECK (situacao IN ('PENDENTE', 'ATIVO', 'SUSPENSO')),

    CONSTRAINT ck_perfil_uf
        CHECK (uf IS NULL OR uf ~ '^[A-Z]{2}$'),

    CONSTRAINT ck_perfil_whatsapp
        CHECK (
            whatsapp_e164 IS NULL
            OR whatsapp_e164 ~ '^\+[1-9][0-9]{0,14}$'
        )
);

CREATE INDEX idx_perfil_localizacao
    ON perfis_profissionais (situacao, municipio, uf);


-- 3. CATEGORIAS DE SERVICOS
CREATE TABLE categorias_servico (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    nome VARCHAR(100) NOT NULL,
    descricao TEXT,
    ativa BOOLEAN NOT NULL DEFAULT TRUE,
    criado_em TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE UNIQUE INDEX uk_categoria_nome
    ON categorias_servico (LOWER(nome));


-- 4. RELACIONAMENTO PROFISSIONAL / CATEGORIA
CREATE TABLE profissional_categoria (
    profissional_id UUID NOT NULL,
    categoria_id UUID NOT NULL,

    PRIMARY KEY (profissional_id, categoria_id),

    CONSTRAINT fk_pc_profissional
        FOREIGN KEY (profissional_id)
        REFERENCES perfis_profissionais(id)
        ON DELETE CASCADE,

    CONSTRAINT fk_pc_categoria
        FOREIGN KEY (categoria_id)
        REFERENCES categorias_servico(id)
);

CREATE INDEX idx_pc_categoria
    ON profissional_categoria (categoria_id);


-- 5. SOLICITACOES DE SERVICOS
CREATE TABLE solicitacoes_servico (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    cliente_id UUID NOT NULL,
    profissional_id UUID NOT NULL,
    categoria_id UUID NOT NULL,
    descricao TEXT NOT NULL,
    local_servico TEXT NOT NULL,
    status VARCHAR(32) NOT NULL DEFAULT 'PENDENTE',
    motivo_cancelamento TEXT,
    cancelada_por UUID,
    criada_em TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    atualizada_em TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_solicitacao_cliente
        FOREIGN KEY (cliente_id)
        REFERENCES usuarios(id),

    CONSTRAINT fk_solicitacao_profissional
        FOREIGN KEY (profissional_id)
        REFERENCES perfis_profissionais(id),

    CONSTRAINT fk_solicitacao_categoria
        FOREIGN KEY (categoria_id)
        REFERENCES categorias_servico(id),

    CONSTRAINT fk_solicitacao_cancelada_por
        FOREIGN KEY (cancelada_por)
        REFERENCES usuarios(id),

    CONSTRAINT ck_solicitacao_status
        CHECK (status IN (
            'PENDENTE',
            'ACEITA',
            'RECUSADA',
            'EM_NEGOCIACAO',
            'EM_EXECUCAO',
            'AGUARDANDO_CONFIRMACAO',
            'CONCLUIDA',
            'CANCELADA'
        )),

    CONSTRAINT uk_solicitacao_participantes
        UNIQUE (id, cliente_id, profissional_id)
);

CREATE INDEX idx_solicitacao_cliente
    ON solicitacoes_servico (cliente_id, criada_em DESC);

CREATE INDEX idx_solicitacao_profissional
    ON solicitacoes_servico (profissional_id, status, criada_em DESC);


-- 6. ANEXOS DAS SOLICITACOES
CREATE TABLE anexos_solicitacao (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    solicitacao_id UUID NOT NULL,
    arquivo_url TEXT NOT NULL,
    tipo_mime VARCHAR(150) NOT NULL,
    enviado_por UUID NOT NULL,
    criado_em TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_anexo_solicitacao
        FOREIGN KEY (solicitacao_id)
        REFERENCES solicitacoes_servico(id),

    CONSTRAINT fk_anexo_usuario
        FOREIGN KEY (enviado_por)
        REFERENCES usuarios(id)
);

CREATE INDEX idx_anexo_solicitacao
    ON anexos_solicitacao (solicitacao_id);


-- 7. AVALIACOES
CREATE TABLE avaliacoes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    solicitacao_id UUID NOT NULL UNIQUE,
    cliente_id UUID NOT NULL,
    profissional_id UUID NOT NULL,
    nota SMALLINT NOT NULL,
    comentario TEXT,
    visivel BOOLEAN NOT NULL DEFAULT TRUE,
    criada_em TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_avaliacao_solicitacao_participantes
        FOREIGN KEY (
            solicitacao_id,
            cliente_id,
            profissional_id
        )
        REFERENCES solicitacoes_servico (
            id,
            cliente_id,
            profissional_id
        ),

    CONSTRAINT ck_avaliacao_nota
        CHECK (nota BETWEEN 1 AND 5)
);

CREATE INDEX idx_avaliacao_profissional
    ON avaliacoes (profissional_id, visivel);


-- 8. HISTORICO DAS SOLICITACOES
CREATE TABLE historico_solicitacao (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    solicitacao_id UUID NOT NULL,
    status_anterior VARCHAR(32),
    status_novo VARCHAR(32) NOT NULL,
    ator_id UUID NOT NULL,
    motivo TEXT,
    criado_em TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_historico_solicitacao
        FOREIGN KEY (solicitacao_id)
        REFERENCES solicitacoes_servico(id),

    CONSTRAINT fk_historico_ator
        FOREIGN KEY (ator_id)
        REFERENCES usuarios(id),

    CONSTRAINT ck_historico_status
        CHECK (
            status_novo IN (
                'PENDENTE',
                'ACEITA',
                'RECUSADA',
                'EM_NEGOCIACAO',
                'EM_EXECUCAO',
                'AGUARDANDO_CONFIRMACAO',
                'CONCLUIDA',
                'CANCELADA'
            )
        )
);

CREATE INDEX idx_historico_solicitacao
    ON historico_solicitacao (solicitacao_id, criado_em DESC);