# ConectaObra — Modelo de Dados Inicial

## Relacionamentos principais

- `Usuario` 1:0..1 `PerfilProfissional` (para contas profissionais).
- `Usuario` 1:N `SolicitacaoServico` como cliente.
- `PerfilProfissional` 1:N `SolicitacaoServico` como prestador.
- `CategoriaServico` N:N `PerfilProfissional`, por `ProfissionalCategoria`.
- `SolicitacaoServico` 1:N `AnexoSolicitacao`.
- `SolicitacaoServico` 1:0..1 `Avaliacao` (no máximo uma avaliação por solicitação).
- `SolicitacaoServico` 1:N `HistoricoSolicitacao`.

## Tabelas e restrições propostas

### usuarios
- `id UUID PRIMARY KEY`
- `nome VARCHAR(120) NOT NULL`
- `email VARCHAR(180) NOT NULL UNIQUE`
- `telefone VARCHAR(20)`
- `senha_hash VARCHAR(255) NOT NULL`
- `tipo VARCHAR(20) NOT NULL` — CLIENTE, PROFISSIONAL, ADMIN
- `ativo BOOLEAN NOT NULL DEFAULT TRUE`
- `criado_em TIMESTAMP WITH TIME ZONE NOT NULL`

### perfil_profissional
- `id UUID PRIMARY KEY`
- `usuario_id UUID NOT NULL UNIQUE REFERENCES usuarios(id)`
- `descricao TEXT`
- `whatsapp_e164 VARCHAR(20) NOT NULL`
- `municipio VARCHAR(100) NOT NULL`, `uf CHAR(2) NOT NULL`
- `foto_url TEXT`, `situacao VARCHAR(20) NOT NULL`

### categorias_servico
- `id UUID PRIMARY KEY`, `nome VARCHAR(100) NOT NULL UNIQUE`, `descricao TEXT`, `ativa BOOLEAN NOT NULL`

### profissional_categorias
- `profissional_id UUID REFERENCES perfil_profissional(id)`
- `categoria_id UUID REFERENCES categorias_servico(id)`
- chave primária composta (`profissional_id`, `categoria_id`)

### solicitacoes_servico
- `id UUID PRIMARY KEY`
- `cliente_id UUID NOT NULL REFERENCES usuarios(id)`
- `profissional_id UUID NOT NULL REFERENCES perfil_profissional(id)`
- `categoria_id UUID NOT NULL REFERENCES categorias_servico(id)`
- `descricao TEXT NOT NULL`
- `logradouro`, `numero`, `complemento`, `bairro`, `cep`, `municipio`, `uf` — conforme política de endereço
- `status VARCHAR(30) NOT NULL`
- `criado_em`, `atualizado_em TIMESTAMP WITH TIME ZONE NOT NULL`

### anexos_solicitacao
- `id UUID PRIMARY KEY`, `solicitacao_id UUID NOT NULL REFERENCES solicitacoes_servico(id)`
- `arquivo_url TEXT NOT NULL`, `tipo_mime VARCHAR(100)`, `enviado_por UUID REFERENCES usuarios(id)`, `criado_em TIMESTAMP WITH TIME ZONE`

### avaliacoes
- `id UUID PRIMARY KEY`, `solicitacao_id UUID NOT NULL UNIQUE REFERENCES solicitacoes_servico(id)`
- `cliente_id UUID NOT NULL REFERENCES usuarios(id)`, `profissional_id UUID NOT NULL REFERENCES perfil_profissional(id)`
- `nota SMALLINT NOT NULL CHECK (nota BETWEEN 1 AND 5)`, `comentario VARCHAR(1000)`, `visivel BOOLEAN NOT NULL DEFAULT TRUE`, `criada_em TIMESTAMP WITH TIME ZONE NOT NULL`

### historico_solicitacao
- `id UUID PRIMARY KEY`, `solicitacao_id UUID NOT NULL REFERENCES solicitacoes_servico(id)`
- `status_anterior VARCHAR(30)`, `status_novo VARCHAR(30) NOT NULL`
- `ator_id UUID NOT NULL REFERENCES usuarios(id)`, `motivo TEXT`, `criado_em TIMESTAMP WITH TIME ZONE NOT NULL`

**Índices sugeridos:** `usuarios(email)` único; `perfil_profissional(situacao, municipio, uf)`; `profissional_categorias(categoria_id, profissional_id)`; `solicitacoes_servico(cliente_id, criado_em)`; `solicitacoes_servico(profissional_id, status, criado_em)`; `avaliacoes(profissional_id, criada_em)`.

**Importante:** este é um modelo lógico inicial. O modelo físico e as migrations Flyway deverão ser criados e validados antes de implementar os CRUDs.
