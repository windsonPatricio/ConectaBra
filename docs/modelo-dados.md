ConectaObra — Modelo de Dados
Versão do documento: 2.0
Data de atualização: 04/12/2026
Status: Modelo alinhado às migrations Flyway V1–V7
Banco de dados: PostgreSQL 16
Identificadores: UUID
Datas: TIMESTAMPTZ, armazenadas em UTC
Este documento descreve o modelo físico implementado nas migrations do backend. Em caso de divergência, as migrations Flyway versionadas são a referência para a estrutura efetivamente aplicada ao banco.

1. Visão geral
O banco de dados do ConectaObra utiliza PostgreSQL e é versionado pelo Flyway. O modelo contempla contas de usuários, perfis profissionais, categorias e suas associações, solicitações, anexos, avaliações, históricos, notificações e recuperação de senha.

As tabelas principais são:
1. usuarios
2. perfis_profissionais
3. categorias_servico
4. profissional_categoria
5. solicitacoes_servico
6. anexos_solicitacao
7. avaliacoes
8. historico_solicitacao
9. historico_situacao_profissional
10. notificacoes
11. historico_moderacao_avaliacoes
12. recuperacoes_senha
2. Relacionamentos
- usuarios 1:0..1 perfis_profissionais: uma conta profissional possui um perfil profissional; a relação é única por usuario_id.
- usuarios 1:N solicitacoes_servico: um usuário cliente pode abrir várias solicitações.
- perfis_profissionais 1:N solicitacoes_servico: um perfil profissional pode receber várias solicitações.
- categorias_servico 1:N solicitacoes_servico: cada solicitação referencia uma categoria.
- perfis_profissionais N:N categorias_servico, por meio de profissional_categoria.
- solicitacoes_servico 1:N anexos_solicitacao.
- solicitacoes_servico 1:0..1 avaliacoes: solicitacao_id é único em avaliações.
- solicitacoes_servico 1:N historico_solicitacao.
- perfis_profissionais 1:N historico_situacao_profissional.
- usuarios 1:N notificacoes como destinatário; cada notificação também referencia uma solicitação.
- avaliacoes 1:N historico_moderacao_avaliacoes.
- usuarios 1:N recuperacoes_senha.
3. Dicionário de dados
3.1 usuarios
Armazena contas e dados básicos de autenticação.
Coluna	Tipo	Restrições / finalidade
id	UUID	Chave primária.
nome	VARCHAR(120)	Obrigatório.
email	VARCHAR(254)	Obrigatório; índice único em LOWER(email).
telefone	VARCHAR(20)	Obrigatório.
senha_hash	VARCHAR(255)	Obrigatório; armazena hash, não senha em texto puro.
tipo	VARCHAR(20)	Obrigatório; CLIENTE, PROFISSIONAL ou ADMIN.
ativo	BOOLEAN	Obrigatório; padrão TRUE.
criado_em	TIMESTAMPTZ	Obrigatório; padrão CURRENT_TIMESTAMP.
atualizado_em	TIMESTAMPTZ	Obrigatório; padrão CURRENT_TIMESTAMP.


A unicidade do e-mail é aplicada sem distinção entre maiúsculas e minúsculas por índice funcional.
3.2 perfis_profissionais
Armazena informações específicas do profissional.
Coluna	Tipo	Restrições / finalidade
id	UUID	Chave primária.
usuario_id	UUID	Obrigatório, único, FK para usuarios(id).
descricao	TEXT	Descrição profissional.
whatsapp_e164	VARCHAR(16)	Número de contato em formato internacional, quando informado.
municipio	VARCHAR(120)	Município.
uf	VARCHAR(2)	UF; a migration V2 ajusta o tipo para dois caracteres.
foto_url	TEXT	Referência/nome do arquivo da foto.
situacao	VARCHAR(20)	Obrigatório; padrão PENDENTE; valores: PENDENTE, ATIVO, SUSPENSO.
criado_em	TIMESTAMPTZ	Obrigatório; padrão CURRENT_TIMESTAMP.
atualizado_em	TIMESTAMPTZ	Obrigatório; padrão CURRENT_TIMESTAMP.


Há restrições para a sigla da UF e para o formato E.164 do WhatsApp quando os campos são informados. A situação inicial do perfil é PENDENTE.
3.3 categorias_servico
Catálogo de especialidades disponíveis.
Coluna	Tipo	Restrições / finalidade
id	UUID	Chave primária.
nome	VARCHAR(100)	Obrigatório; índice único case-insensitive.
descricao	TEXT	Descrição da categoria.
ativa	BOOLEAN	Obrigatório; padrão TRUE.
criado_em	TIMESTAMPTZ	Obrigatório; padrão CURRENT_TIMESTAMP.


A migration V3 insere categorias iniciais, entre elas Pedreiro, Eletricista, Encanador, Pintor, Marceneiro, Gesseiro, Serralheiro e Telhadista.
3.4 profissional_categoria
Tabela associativa N:N entre perfis profissionais e categorias.
Coluna	Tipo	Restrições / finalidade
profissional_id	UUID	FK para perfis_profissionais(id), com exclusão em cascata.
categoria_id	UUID	FK para categorias_servico(id).


A chave primária é composta por (profissional_id, categoria_id). Existe índice para consulta por categoria.
3.5 solicitacoes_servico
Registra pedidos de serviço feitos por clientes a profissionais.
Coluna	Tipo	Restrições / finalidade
id	UUID	Chave primária.
cliente_id	UUID	Obrigatório; FK para usuarios(id).
profissional_id	UUID	Obrigatório; FK para perfis_profissionais(id).
categoria_id	UUID	Obrigatório; FK para categorias_servico(id).
descricao	TEXT	Obrigatória.
local_servico	TEXT	Obrigatório; local de atendimento em texto.
status	VARCHAR(32)	Obrigatório; padrão PENDENTE.
motivo_cancelamento	TEXT	Motivo registrado no cancelamento.
cancelada_por	UUID	FK opcional para usuarios(id).
criada_em	TIMESTAMPTZ	Obrigatório; padrão CURRENT_TIMESTAMP.
atualizada_em	TIMESTAMPTZ	Obrigatório; padrão CURRENT_TIMESTAMP.


Valores permitidos para status: PENDENTE, ACEITA, RECUSADA, EM_NEGOCIACAO, EM_EXECUCAO, AGUARDANDO_CONFIRMACAO, CONCLUIDA e CANCELADA.

Existe uma restrição única composta em (id, cliente_id, profissional_id), utilizada também para garantir que uma avaliação corresponda aos participantes corretos da solicitação. Índices auxiliam consultas por cliente e por profissional/status.
3.6 anexos_solicitacao
Armazena metadados dos arquivos enviados para uma solicitação. O conteúdo binário permanece no armazenamento de arquivos configurado pela aplicação, não como BLOB nesta tabela.
Coluna	Tipo	Restrições / finalidade
id	UUID	Chave primária.
solicitacao_id	UUID	Obrigatório; FK para solicitacoes_servico(id).
arquivo_url	TEXT	Obrigatório; nome/referência interna do arquivo.
tipo_mime	VARCHAR(150)	Obrigatório.
enviado_por	UUID	Obrigatório; FK para usuarios(id).
criado_em	TIMESTAMPTZ	Obrigatório; padrão CURRENT_TIMESTAMP.


Existe índice por solicitacao_id.
3.7 avaliacoes
Armazena a avaliação feita pelo cliente após a conclusão do serviço.
Coluna	Tipo	Restrições / finalidade
id	UUID	Chave primária.
solicitacao_id	UUID	Obrigatório e único por avaliação.
cliente_id	UUID	Obrigatório.
profissional_id	UUID	Obrigatório; referencia o perfil profissional.
nota	SMALLINT	Obrigatória; CHECK (nota BETWEEN 1 AND 5).
comentario	TEXT	Comentário opcional.
visivel	BOOLEAN	Obrigatório; padrão TRUE.
criada_em	TIMESTAMPTZ	Obrigatório; padrão CURRENT_TIMESTAMP.


A integridade referencial utiliza uma FK composta (solicitacao_id, cliente_id, profissional_id) para (id, cliente_id, profissional_id) em solicitacoes_servico. Assim, a avaliação fica vinculada à solicitação e aos participantes correspondentes. Há índice por profissional e visibilidade.
3.8 historico_solicitacao
Registra alterações de estado e eventos relevantes da solicitação.
Coluna	Tipo	Restrições / finalidade
id	UUID	Chave primária.
solicitacao_id	UUID	Obrigatório; FK para solicitacoes_servico(id).
status_anterior	VARCHAR(32)	Estado anterior; pode ser nulo no primeiro registro.
status_novo	VARCHAR(32)	Obrigatório; estado novo validado por CHECK.
ator_id	UUID	Obrigatório; FK para usuarios(id).
motivo	TEXT	Motivo ou descrição do evento.
criado_em	TIMESTAMPTZ	Obrigatório; padrão CURRENT_TIMESTAMP.


Existe índice por solicitação e data.
3.9 historico_situacao_profissional
Mantém a auditoria de mudanças de situação do perfil profissional.
Coluna	Tipo	Restrições / finalidade
id	UUID	Chave primária.
perfil_profissional_id	UUID	Obrigatório; FK para perfis_profissionais(id).
situacao_anterior	VARCHAR(20)	Situação anterior.
situacao_nova	VARCHAR(20)	Situação nova; valores aceitos ATIVO ou SUSPENSO.
administrador_id	UUID	Obrigatório; FK para usuarios(id).
motivo	TEXT	Justificativa, quando aplicável.
criado_em	TIMESTAMPTZ	Obrigatório; padrão CURRENT_TIMESTAMP.


Há CHECKs para os valores de situação e para impedir que situação anterior e nova sejam iguais. Índices apoiam consultas por perfil/data e administrador/data.
3.10 notificacoes
Armazena notificações relacionadas às solicitações.
Coluna	Tipo	Restrições / finalidade
id	UUID	Chave primária.
destinatario_id	UUID	Obrigatório; FK para usuarios(id).
solicitacao_id	UUID	Obrigatório; FK para solicitacoes_servico(id).
tipo	VARCHAR(40)	Obrigatório; limitado aos tipos definidos pela aplicação.
titulo	VARCHAR(120)	Obrigatório.
mensagem	TEXT	Obrigatória.
lida	BOOLEAN	Obrigatório; padrão FALSE.
criada_em	TIMESTAMPTZ	Obrigatório; padrão CURRENT_TIMESTAMP.
lida_em	TIMESTAMPTZ	Data/hora da leitura; opcional.


Tipos utilizados: NOVA_SOLICITACAO, SOLICITACAO_ACEITA, SOLICITACAO_RECUSADA, NEGOCIACAO_INICIADA, EXECUCAO_INICIADA, SERVICO_FINALIZADO, CONCLUSAO_CONFIRMADA e SOLICITACAO_CANCELADA. Há índice para listagem por destinatário/data e índice parcial para notificações não lidas.
3.11 historico_moderacao_avaliacoes
Registra alterações administrativas de visibilidade das avaliações.
Coluna	Tipo	Restrições / finalidade
id	UUID	Chave primária.
avaliacao_id	UUID	Obrigatório; FK para avaliacoes(id).
administrador_id	UUID	Obrigatório; FK para usuarios(id).
visibilidade_anterior	BOOLEAN	Estado antes da moderação.
visibilidade_nova	BOOLEAN	Estado após a moderação.
motivo	TEXT	Obrigatório e não pode ser vazio após TRIM.
criado_em	TIMESTAMPTZ	Obrigatório; padrão CURRENT_TIMESTAMP.


Um CHECK impede registros sem mudança efetiva de visibilidade. Existe índice por avaliação e data descendente.
3.12 recuperacoes_senha
Armazena solicitações de recuperação de senha sem guardar o código em texto puro.
Coluna	Tipo	Restrições / finalidade
id	UUID	Chave primária.
usuario_id	UUID	Obrigatório; FK para usuarios(id) com ON DELETE CASCADE.
codigo_hash	VARCHAR(100)	Obrigatório; hash do código enviado por e-mail.
criado_em	TIMESTAMPTZ	Obrigatório; padrão CURRENT_TIMESTAMP.
expira_em	TIMESTAMPTZ	Obrigatório; deve ser posterior a criado_em.
utilizado_em	TIMESTAMPTZ	Data de utilização/invalidação; opcional.
tentativas	SMALLINT	Obrigatório; padrão 0; CHECK entre 0 e 5.


Há índices por usuário/data e por expiração para registros ainda pendentes. Um índice único parcial permite apenas uma recuperação pendente por usuário.
4. Integridade e regras relevantes
- Chaves primárias UUID e chaves estrangeiras mantêm os relacionamentos entre as entidades.
- E-mails são únicos sem distinção entre maiúsculas e minúsculas.
- Uma avaliação por solicitação é garantida por unicidade no banco e validação no serviço.
- A nota da avaliação deve estar entre 1 e 5.
- Os status de solicitação, tipos de notificação e situações profissionais possuem valores limitados por CHECKs.
- A auditoria de alterações de situação profissional e moderação de avaliações preserva o administrador responsável, valores anterior/novo, justificativa e data.
- O código de recuperação é armazenado como hash; há limite de tentativas e unicidade de recuperação pendente.
- Arquivos de anexos ficam fora do PostgreSQL; o banco guarda seus metadados e sua referência interna.
5. Índices relevantes
As migrations criam, entre outros, índices para:
- e-mail normalizado de usuário;
- situação e localização do perfil profissional;
- nome normalizado de categoria;
- categoria na associação profissional/categoria;
- solicitações por cliente e data;
- solicitações por profissional, status e data;
- anexos por solicitação;
- avaliações por profissional e visibilidade;
- histórico de solicitações por solicitação e data;
- histórico de situação profissional por perfil/data e administrador/data;
- notificações por destinatário/data e notificações não lidas;
- histórico de moderação por avaliação/data;
- recuperações de senha por usuário/data e expiração, com índice único parcial para pendências.
6. Histórico de migrations Flyway
Migration	Responsabilidade
V1__create_initial_schema.sql	Cria usuários, perfis profissionais, categorias, associação profissional/categoria, solicitações, anexos, avaliações e histórico de solicitações, além das primeiras constraints e índices.
V2__adjust_uf_column_type.sql	Ajusta perfis_profissionais.uf para VARCHAR(2).
V3__insert_initial_categories.sql	Insere categorias iniciais sem duplicar nomes existentes.
V4__create_professional_audit.sql	Cria historico_situacao_profissional.
V5__create_notifications.sql	Cria notificacoes, constraints de tipo e índices.
V6__historico_moderacao_avaliacoes.sql	Cria historico_moderacao_avaliacoes e suas constraints e índice.
V7__create_password_reset.sql	Cria recuperacoes_senha, limite de tentativas, regra de expiração e índice único parcial de recuperação pendente.


7. Diagrama conceitual simplificado
```mermaid
erDiagram
    USUARIOS ||--o| PERFIS_PROFISSIONAIS : possui
    PERFIS_PROFISSIONAIS ||--o{ PROFISSIONAL_CATEGORIA : associa
    CATEGORIAS_SERVICO ||--o{ PROFISSIONAL_CATEGORIA : classifica
    USUARIOS ||--o{ SOLICITACOES_SERVICO : cliente
    PERFIS_PROFISSIONAIS ||--o{ SOLICITACOES_SERVICO : recebe
    CATEGORIAS_SERVICO ||--o{ SOLICITACOES_SERVICO : categoriza
    SOLICITACOES_SERVICO ||--o{ ANEXOS_SOLICITACAO : possui
    SOLICITACOES_SERVICO ||--o| AVALIACOES : recebe
    SOLICITACOES_SERVICO ||--o{ HISTORICO_SOLICITACAO : registra
    PERFIS_PROFISSIONAIS ||--o{ HISTORICO_SITUACAO_PROFISSIONAL : audita
    USUARIOS ||--o{ NOTIFICACOES : recebe
    SOLICITACOES_SERVICO ||--o{ NOTIFICACOES : referencia
    AVALIACOES ||--o{ HISTORICO_MODERACAO_AVALIACOES : audita
    USUARIOS ||--o{ RECUPERACOES_SENHA : solicita
```
8. Arquivos e armazenamento
O PostgreSQL mantém metadados dos anexos e fotos de perfil. O conteúdo dos arquivos é armazenado no diretório configurado pela aplicação. Para anexos de solicitações, o serviço valida conteúdo e formato JPEG, PNG ou WEBP e limita o tamanho a 5 MB. O caminho físico não deve ser exposto diretamente ao público; o download passa por endpoint autenticado e com verificação de participação na solicitação ou papel administrativo.
9. Evolução do modelo
Alterações estruturais devem ser realizadas por novas migrations Flyway, sem editar migrations já aplicadas em ambientes compartilhados. A documentação deve ser atualizada juntamente com a migration correspondente. Antes de produção, devem ser definidos política de backup, retenção, restauração e gestão de dados pessoais conforme as obrigações legais aplicáveis.