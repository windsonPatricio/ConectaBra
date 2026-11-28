# ConectaObra — Documento de Requisitos e Arquitetura Inicial

**Versão:** 1.0  
**Data:** 07/11/2026  
**Status:** Baseline inicial para validação  
**Plataformas:** Android e iOS  
**Segmento:** Construção, reformas e manutenção  
**Nome do produto:** ConectaObra

## 1. Visão do produto

O ConectaObra será um aplicativo mobile que conecta clientes a profissionais que prestam serviços de construção, reforma e manutenção. O cliente poderá criar uma conta, pesquisar profissionais por especialidade e localização, consultar o perfil e as avaliações, registrar uma solicitação, acompanhar seu andamento e avaliar o serviço após a conclusão. O profissional poderá divulgar seus serviços, receber solicitações e atualizar o status dos atendimentos.

O pagamento será combinado e realizado diretamente entre cliente e profissional, fora do aplicativo. A comunicação comercial ocorrerá pelo WhatsApp, aberto pelo próprio aplicativo por meio de um link de contato. O ConectaObra manterá o registro da solicitação e de seus estados, mas não armazenará conversas do WhatsApp nem processará pagamentos na primeira versão.

## 2. Objetivos e indicadores

- Reduzir o esforço necessário para encontrar profissionais de construção, reforma e manutenção.
- Dar visibilidade a especialidades, localização, portfólio e reputação dos profissionais.
- Padronizar o registro e o acompanhamento de solicitações.
- Criar um histórico verificável de serviços concluídos e avaliações.

**Indicadores sugeridos:** cadastros concluídos; profissionais ativos; buscas realizadas; solicitações criadas; taxa de aceite; taxa de conclusão; percentual de solicitações avaliadas; média de avaliação; usuários recorrentes.

## 3. Escopo

### 3.1 Incluído no MVP

1. Aplicativo Flutter para Android e iOS.
2. Cadastro, login, recuperação de acesso e edição básica do perfil.
3. Perfis distintos de cliente e profissional, além de perfil administrativo no backend.
4. Cadastro profissional com descrição, especialidades, município/UF, WhatsApp e foto/portfólio básico.
5. Catálogo de categorias e busca de profissionais por categoria e localização.
6. Perfil público do profissional com informações, portfólio e avaliações.
7. Criação de solicitação com categoria, descrição, local de atendimento e anexos fotográficos.
8. Caixa de solicitações recebidas para o profissional e histórico para o cliente.
9. Atualização controlada de status da solicitação.
10. Abertura de conversa no WhatsApp por ação explícita do usuário.
11. Avaliação de 1 a 5 estrelas e comentário após confirmação de conclusão.
12. Administração básica para ativar/suspender profissionais, gerenciar categorias e moderar avaliações.

### 3.2 Fora do MVP

- Pagamento, cobrança, split, carteira ou retenção de valores dentro do aplicativo.
- Chat próprio, chamadas de voz/vídeo ou armazenamento de conversas.
- Orçamento automático, leilão de propostas ou precificação garantida.
- Rastreamento GPS em tempo real.
- Assinaturas, planos pagos, publicidade e comissões automatizadas.
- Emissão de nota fiscal ou gestão financeira do profissional.
- Verificação documental automatizada ou integração com serviços externos de identidade.

## 4. Papéis e permissões

| Papel | Capacidades principais |
|---|---|
| Visitante | Ver apresentação e iniciar cadastro/login. Não solicita nem avalia. |
| Cliente | Gerenciar perfil; pesquisar; consultar profissionais; criar e acompanhar suas solicitações; abrir WhatsApp; confirmar conclusão; avaliar serviços próprios concluídos. |
| Profissional | Gerenciar perfil e especialidades; definir WhatsApp; consultar solicitações recebidas; aceitar/recusar; atualizar andamento; marcar serviço para confirmação de conclusão. |
| Administrador | Gerenciar usuários, categorias, situação dos profissionais e moderação; consultar registros operacionais e histórico de status. |

Uma conta terá um tipo principal (CLIENTE, PROFISSIONAL ou ADMIN). A possibilidade de uma mesma conta atuar como cliente e profissional simultaneamente deverá ser decidida antes da implementação de autorização; para o MVP, recomenda-se manter um tipo principal e permitir suporte administrativo para alteração controlada.

## 5. Jornada principal

1. Usuário instala o ConectaObra, cria conta ou entra.
2. Cliente escolhe categoria e informa município/UF ou usa filtros disponíveis.
3. Aplicativo exibe profissionais ativos compatíveis com os filtros.
4. Cliente consulta perfil, especialidades, portfólio e avaliações.
5. Cliente cria solicitação para um profissional, descrevendo o trabalho e o local de atendimento.
6. Profissional recebe a solicitação na área logada e aceita ou recusa.
7. As partes podem abrir o WhatsApp para combinar detalhes, prazo e preço. O pagamento é feito fora do ConectaObra.
8. Profissional atualiza a solicitação para EM_EXECUCAO e, ao finalizar, AGUARDANDO_CONFIRMACAO.
9. Cliente confirma a conclusão. A solicitação passa a CONCLUIDA e a avaliação fica habilitada.
10. Cliente envia uma única avaliação; a reputação é recalculada/exibida no perfil.

## 6. Requisitos funcionais

### 6.1 Conta e perfil

- **RF-001 — Cadastro:** o sistema deve permitir criar conta com nome, e-mail, telefone e senha.
- **RF-002 — Autenticação:** o sistema deve permitir login por e-mail e senha.
- **RF-003 — Recuperação:** o sistema deve oferecer fluxo de recuperação de acesso por canal validado.
- **RF-004 — Perfil do cliente:** o cliente deve visualizar e editar seus dados básicos e endereço preferencial.
- **RF-005 — Perfil profissional:** o profissional deve cadastrar descrição, foto, município/UF, telefone WhatsApp e especialidades.
- **RF-006 — Portfólio:** o profissional deve poder adicionar e remover imagens de trabalhos, sujeitas a regras de formato e tamanho.
- **RF-007 — Situação profissional:** o sistema deve permitir ativar, suspender ou deixar pendente um perfil profissional.

### 6.2 Pesquisa e descoberta

- **RF-008 — Categorias:** o sistema deve listar categorias e especialidades de serviços.
- **RF-009 — Busca:** o cliente deve pesquisar profissionais por categoria/especialidade e localização.
- **RF-010 — Filtros:** a busca deve permitir filtros como nota mínima e, quando disponível, ordenação por relevância/avaliação.
- **RF-011 — Perfil público:** o cliente deve consultar perfil, descrição, especialidades, portfólio, área de atendimento e avaliações de um profissional ativo.

### 6.3 Solicitação e acompanhamento

- **RF-012 — Criar solicitação:** o cliente deve enviar categoria, profissional escolhido, descrição, localização do serviço e anexos opcionais.
- **RF-013 — Recebidas:** o profissional deve visualizar solicitações destinadas a ele.
- **RF-014 — Aceitar/recusar:** o profissional deve aceitar ou recusar uma solicitação pendente e, em caso de recusa, informar motivo opcional.
- **RF-015 — Atualizar andamento:** o profissional deve atualizar status conforme as transições autorizadas.
- **RF-016 — Histórico:** cliente e profissional devem consultar o histórico das solicitações das quais participam.
- **RF-017 — Cancelar:** o sistema deve permitir cancelamento conforme regras de status e registrar responsável e motivo.
- **RF-018 — Detalhes:** o sistema deve apresentar data, status, descrição, categoria, local e participantes da solicitação.

### 6.4 WhatsApp e contato

- **RF-019 — Contato externo:** o sistema deve disponibilizar ação para abrir conversa no WhatsApp do profissional.
- **RF-020 — Mensagem inicial:** o sistema poderá preencher uma mensagem inicial com identificador da solicitação, sem incluir dados sensíveis desnecessários.
- **RF-021 — Registro:** a solicitação e suas mudanças de status devem permanecer registradas no ConectaObra, mesmo quando a conversa ocorrer no WhatsApp.

### 6.5 Avaliações

- **RF-022 — Avaliar:** o cliente deve avaliar de 1 a 5 estrelas e poderá escrever comentário após a solicitação ser concluída.
- **RF-023 — Unicidade:** o sistema deve impedir mais de uma avaliação do mesmo cliente para a mesma solicitação.
- **RF-024 — Exibição:** o perfil profissional deve exibir média e quantidade de avaliações válidas.
- **RF-025 — Moderação:** administrador deve poder ocultar avaliação que viole regras, preservando registro de auditoria.

### 6.6 Administração e suporte

- **RF-026 — Usuários:** administrador deve consultar, ativar e suspender contas conforme permissões.
- **RF-027 — Categorias:** administrador deve cadastrar, editar, ativar e desativar categorias.
- **RF-028 — Profissionais:** administrador deve aprovar, suspender ou reativar perfis profissionais.
- **RF-029 — Auditoria:** o sistema deve registrar autor, data, status anterior e novo status nas mudanças relevantes.
- **RF-030 — Denúncia/suporte:** o sistema deve disponibilizar canal de suporte ou denúncia com registro mínimo do motivo e referência ao usuário/solicitação.

## 7. Regras de negócio

- **RN-001:** apenas usuários autenticados podem criar solicitações.
- **RN-002:** somente profissionais ativos e não suspensos aparecem na busca pública.
- **RN-003:** a solicitação pertence a um cliente e a um profissional; ambos devem estar ativos no momento da operação.
- **RN-004:** o profissional destinatário é o único que pode aceitar ou recusar a solicitação.
- **RN-005:** transições de status devem ser validadas no backend; o aplicativo não pode alterar status arbitrariamente.
- **RN-006:** fluxo sugerido: PENDENTE → ACEITA ou RECUSADA; ACEITA → EM_NEGOCIACAO ou EM_EXECUCAO; EM_NEGOCIACAO → EM_EXECUCAO; EM_EXECUCAO → AGUARDANDO_CONFIRMACAO; AGUARDANDO_CONFIRMACAO → CONCLUIDA. Cancelamento será permitido apenas nos estados definidos pela política do produto e sempre auditado.
- **RN-007:** apenas o cliente dono da solicitação pode confirmar sua conclusão.
- **RN-008:** somente solicitações CONCLUIDAS podem receber avaliação.
- **RN-009:** cada solicitação concluída pode ter no máximo uma avaliação do cliente solicitante.
- **RN-010:** nota deve ser número inteiro entre 1 e 5.
- **RN-011:** pagamento e negociação de preço ocorrem diretamente entre as partes, fora da plataforma; o ConectaObra não garante preço, pagamento ou execução.
- **RN-012:** o WhatsApp é serviço externo; indisponibilidade, mensagens e conteúdo da conversa não são controlados nem armazenados pelo ConectaObra.
- **RN-013:** número de WhatsApp deve ser validado e armazenado em formato internacional E.164; o link de abertura deve remover caracteres não numéricos e incluir código do país.
- **RN-014:** dados de endereço e telefone não devem ser expostos publicamente além do necessário para a funcionalidade e das escolhas de privacidade do usuário.
- **RN-015:** anexos devem ter tipo e tamanho validados e ser armazenados em serviço próprio de arquivos, não como BLOB no banco relacional.

## 8. Requisitos não funcionais

- **RNF-001 — Segurança:** senhas devem ser armazenadas com hash forte (BCrypt ou Argon2); nunca em texto puro.
- **RNF-002 — Transporte:** comunicação entre app e API deve usar HTTPS em produção.
- **RNF-003 — Autorização:** endpoints devem validar identidade, papel e titularidade dos registros.
- **RNF-004 — Privacidade:** coletar apenas dados necessários; obter consentimentos aplicáveis; permitir solicitações de correção e exclusão conforme política e obrigações legais; publicar Política de Privacidade e Termos de Uso.
- **RNF-005 — Auditoria:** mudanças de estado, ações administrativas e moderação devem ser rastreáveis.
- **RNF-006 — Desempenho:** operações comuns de consulta devem buscar resposta em até 2 segundos no percentil 95 sob carga nominal a ser definida em teste.
- **RNF-007 — Disponibilidade:** definir meta operacional antes da publicação; sugestão inicial de 99,5% mensal, condicionada à infraestrutura contratada.
- **RNF-008 — Compatibilidade:** app deve ser desenvolvido em Flutter para Android e iOS; versões mínimas de sistema operacional serão fixadas antes da publicação nas lojas.
- **RNF-009 — Usabilidade:** formulários devem apresentar validações claras, mensagens de erro compreensíveis e estados de carregamento/vazio.
- **RNF-010 — Acessibilidade:** contraste adequado, textos escaláveis, rótulos para controles e suporte a leitores de tela nas telas principais.
- **RNF-011 — Manutenibilidade:** backend organizado por camadas/domínios e mobile por funcionalidades, com testes automatizados.
- **RNF-012 — Backup:** banco deve ter rotina de backup e procedimento testado de restauração antes da produção.

## 9. Modelo conceitual de dados

| Entidade | Campos principais | Relacionamentos/regras |
|---|---|---|
| Usuario | id, nome, email, telefone, senha_hash, tipo, ativo, criado_em | Base de autenticação. E-mail único. |
| PerfilProfissional | id, usuario_id, descricao, whatsapp_e164, municipio, uf, foto_url, situacao | 1:1 com Usuario do tipo PROFISSIONAL. |
| CategoriaServico | id, nome, descricao, ativa | Pode classificar vários profissionais e solicitações. |
| ProfissionalCategoria | profissional_id, categoria_id | Associação N:N. |
| SolicitacaoServico | id, cliente_id, profissional_id, categoria_id, descricao, endereço/local, status, datas | Pertence a um cliente e a um profissional. |
| AnexoSolicitacao | id, solicitacao_id, arquivo_url, tipo_mime, enviado_por, criado_em | 0:N anexos por solicitação. |
| Avaliacao | id, solicitacao_id, cliente_id, profissional_id, nota, comentario, criada_em, visivel | 1:1 com solicitação concluída. Restrição única por solicitação. |
| HistoricoSolicitacao | id, solicitacao_id, status_anterior, status_novo, ator_id, motivo, criado_em | Registra todas as transições. |

**Observações de modelagem:** UUID é recomendado como identificador; datas devem ser armazenadas em UTC e apresentadas no fuso do usuário; a média de avaliações pode ser calculada por consulta ou mantida em cache, desde que seja possível recalculá-la a partir das avaliações válidas.

## 10. API REST — contrato inicial

Prefixo sugerido: `/api`. Respostas em JSON. Autenticação recomendada por token JWT com expiração e renovação segura.

| Método | Rota | Acesso | Finalidade |
|---|---|---|---|
| POST | `/auth/cadastro` | Público | Criar conta |
| POST | `/auth/login` | Público | Autenticar |
| GET | `/auth/me` | Autenticado | Consultar usuário atual |
| GET | `/categorias` | Público | Listar categorias ativas |
| GET | `/profissionais` | Público | Buscar por categoria, município, UF, nota e paginação |
| GET | `/profissionais/{id}` | Público | Consultar perfil público |
| GET | `/profissionais/{id}/avaliacoes` | Público | Consultar avaliações visíveis |
| PUT | `/profissionais/me` | Profissional | Atualizar perfil profissional |
| POST | `/solicitacoes` | Cliente | Criar solicitação |
| GET | `/solicitacoes/minhas` | Cliente | Listar solicitações enviadas |
| GET | `/solicitacoes/recebidas` | Profissional | Listar solicitações recebidas |
| GET | `/solicitacoes/{id}` | Participante/Admin | Consultar detalhe |
| PATCH | `/solicitacoes/{id}/status` | Participante conforme transição | Atualizar status |
| POST | `/solicitacoes/{id}/confirmar-conclusao` | Cliente dono | Confirmar conclusão |
| POST | `/solicitacoes/{id}/avaliacao` | Cliente dono | Registrar avaliação |
| GET | `/admin/usuarios` | Admin | Gestão administrativa |
| PATCH | `/admin/profissionais/{id}/situacao` | Admin | Ativar/suspender profissional |

O backend deve retornar códigos HTTP coerentes (200/201, 400, 401, 403, 404, 409 e 422 quando aplicável), mensagens sem dados internos e identificador de correlação para suporte.

## 11. Arquitetura técnica

- **Mobile:** Flutter/Dart, uma base de código para Android e iOS; camada de apresentação separada de dados e serviços HTTP.
- **Backend:** Java 21 + Spring Boot 3.5.5, API REST, validação no servidor, Spring Data JPA e Spring Security/JWT na etapa de autenticação.
- **Banco:** PostgreSQL 16, migrations versionadas (Flyway recomendado) e restrições de integridade no banco.
- **Arquivos:** armazenamento de imagens em serviço de objetos ou armazenamento compatível, com URLs protegidas quando necessário.
- **Infraestrutura local:** Docker Compose para PostgreSQL; variáveis de ambiente para credenciais e URLs.
- **Integrações:** link externo WhatsApp (`wa.me`) iniciado por ação do usuário; sem API de mensagens no MVP.

A estrutura inicial usa a base tecnológica que já vinha sendo preparada para o ConectaObra. O esqueleto entregue é ponto de partida, não uma aplicação completa de produção: autenticação JWT, CRUDs, migrações, upload de imagens, notificações e testes de integração ainda precisarão ser implementados.

## 12. Estrutura de diretórios proposta

```text
ConectaObra/
├── README.md
├── docker-compose.yml
├── .env.example
├── docs/
│   ├── requisitos.md
│   ├── modelo-dados.md
│   └── api-inicial.md
├── backend/
│   ├── pom.xml
│   └── src/
│       ├── main/java/br/com/conectaobra/
│       │   ├── ConectaObraApplication.java
│       │   ├── config/
│       │   ├── controller/
│       │   ├── dto/
│       │   ├── domain/entity/
│       │   ├── domain/enums/
│       │   ├── exception/
│       │   ├── repository/
│       │   ├── security/
│       │   └── service/
│       ├── main/resources/application.properties
│       └── test/java/br/com/conectaobra/
└── mobile/
    ├── pubspec.yaml
    └── lib/
        ├── main.dart
        ├── app.dart
        ├── core/config/
        ├── core/network/
        ├── core/theme/
        ├── features/auth/{data,domain,presentation}/
        ├── features/profissionais/{data,domain,presentation}/
        ├── features/solicitacoes/{data,domain,presentation}/
        ├── features/avaliacoes/{data,domain,presentation}/
        └── shared/widgets/
```

## 13. Critérios de aceite do MVP

1. Cliente consegue criar conta, entrar e editar seu perfil.
2. Profissional consegue criar perfil, cadastrar especialidades e informar WhatsApp.
3. Cliente encontra profissionais ativos filtrando por categoria e município/UF.
4. Cliente consegue abrir perfil e visualizar avaliações e portfólio.
5. Cliente cria solicitação com descrição e local de atendimento.
6. Profissional visualiza, aceita ou recusa solicitação destinada a ele.
7. Cliente e profissional visualizam o mesmo status e histórico atualizado.
8. Ação de WhatsApp abre o aplicativo/site oficial de conversa para o número correto, sem enviar mensagem automaticamente.
9. Profissional marca serviço como aguardando confirmação e cliente confirma conclusão.
10. Cliente consegue avaliar apenas serviço concluído, uma única vez, com nota válida.
11. Perfil do profissional exibe média calculada a partir das avaliações válidas.
12. Usuário não consegue consultar ou alterar solicitações de terceiros sem permissão.

## 14. Backlog recomendado por fase

**Fase 0 — Fundação:** repositório, ambientes, banco, estrutura de API e app, CI básica, convenções e modelo de dados.

**Fase 1 — Identidade:** cadastro/login, perfil cliente, perfil profissional, autorização por papéis e ativação administrativa.

**Fase 2 — Descoberta:** categorias, cadastro de especialidades, busca filtrada e perfil público.

**Fase 3 — Solicitações:** criação, anexos, caixa de entrada, aceite/recusa, status, cancelamento e histórico.

**Fase 4 — Contato e reputação:** link WhatsApp, confirmação de conclusão, avaliações, média e moderação.

**Fase 5 — Preparação para publicação:** testes, segurança, política de privacidade, termos, backup/restauração, observabilidade e publicação nas lojas.

## 15. Riscos, decisões pendentes e premissas

- Definir se uma conta poderá acumular perfil de cliente e profissional.
- Definir os campos obrigatórios do endereço de atendimento e se o profissional atende em raio ou municípios selecionados.
- Definir limites de fotos, formatos aceitos e fornecedor de armazenamento.
- Definir se perfis profissionais exigem aprovação manual antes de aparecer na busca (recomendado para o lançamento).
- Definir política de cancelamento e tratamento de disputas após início do serviço.
- Definir prazo para confirmação de conclusão pelo cliente e tratamento de ausência de resposta; não automatizar sem regra aprovada.
- Definir política de retenção, exclusão e anonimização de dados, termos de uso e política de privacidade com revisão jurídica compatível com a LGPD.
- Definir versões mínimas de Android/iOS e infraestrutura de produção.
- O WhatsApp precisa estar instalado ou acessível por navegador; o comportamento pode variar por dispositivo.
- Como pagamentos são externos, o usuário deve ser informado de que preço, negociação, execução e pagamento são acertados diretamente entre as partes.

## 16. Glossário

- **MVP:** versão mínima viável com o conjunto essencial de funcionalidades.
- **API REST:** interface HTTP utilizada pelo app para acessar o backend.
- **E.164:** formato internacional padronizado de números telefônicos.
- **Status:** estado atual de uma solicitação.
- **Portfólio:** conjunto de fotos e descrições de trabalhos realizados pelo profissional.
- **JWT:** formato de token usado para autenticação/autorização entre app e API.

---

**Aprovação do escopo:** este documento constitui uma baseline inicial. Alterações de escopo, regras de cancelamento, políticas de dados e requisitos de publicação deverão ser registradas em revisões posteriores.
