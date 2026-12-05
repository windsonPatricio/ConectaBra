ConectaObra — Documento de Requisitos e Arquitetura
Versão: 2.0
Data: 04/12/2026
Status: Documento atualizado conforme a implementação verificada
Plataformas: Aplicativo Flutter e painel administrativo web
Backend: Java 21, Spring Boot 3.5.5
Banco de dados: PostgreSQL 16
Produto: ConectaObra
Esta revisão substitui a baseline inicial. O documento descreve o escopo efetivamente implementado e diferencia funcionalidades existentes, limites conhecidos e itens que permanecem fora do escopo desta versão.

1. Visão do produto
O ConectaObra é uma plataforma que aproxima clientes e profissionais que prestam serviços de construção, reforma e manutenção. A solução é composta por um aplicativo desenvolvido em Flutter, uma API REST em Spring Boot e um painel administrativo web desenvolvido com React e TypeScript.

O cliente pode criar uma conta, pesquisar profissionais, consultar perfis e avaliações, registrar solicitações, acompanhar o andamento, anexar imagens, receber notificações, confirmar a conclusão do serviço e avaliar o profissional. O profissional pode cadastrar e atualizar seu perfil, informar especialidades, consultar solicitações recebidas e atualizar o andamento dos serviços. O administrador utiliza o painel web para acompanhar indicadores e administrar profissionais, solicitações e avaliações.

A negociação comercial e o pagamento são realizados diretamente entre cliente e profissional, fora do ConectaObra. O contato pode ser iniciado pelo WhatsApp do profissional. A plataforma mantém o registro operacional da solicitação, mas não processa pagamentos nem armazena conversas do WhatsApp.
2. Objetivos
- Facilitar a descoberta de profissionais por especialidade e localização.
- Dar visibilidade às informações profissionais e à reputação dos prestadores.
- Registrar solicitações e acompanhar suas mudanças de estado.
- Manter histórico das ações relevantes e notificações para os participantes.
- Oferecer mecanismos administrativos de aprovação/suspensão de profissionais e moderação de avaliações.
- Proteger dados de usuários e impedir acesso a solicitações e arquivos por pessoas não autorizadas.
Indicadores que podem ser acompanhados pelo painel e pela base de dados incluem quantidade de usuários, profissionais por situação, solicitações por estado, avaliações e médias de avaliações. A interpretação de cada indicador deve respeitar os filtros e critérios implementados.
3. Escopo
3.1 Funcionalidades implementadas
1. Cadastro público de clientes e profissionais, com proibição de criação pública de contas administrativas.
2. Login por e-mail e senha, emissão de JWT e consulta do usuário autenticado.
3. Recuperação de senha por código enviado por e-mail.
4. Perfil profissional com descrição, WhatsApp, município/UF, foto e categorias de atuação.
5. Aprovação, suspensão e reativação de perfis profissionais pelo administrador, com histórico de alterações.
6. Consulta de categorias ativas e pesquisa pública de profissionais.
7. Consulta de perfil público do profissional.
8. Criação e acompanhamento de solicitações de serviço.
9. Atualização de status com validação de transições e de titularidade.
10. Cancelamento de solicitações conforme papel e estado, com motivo e registro de auditoria.
11. Confirmação de conclusão pelo cliente.
12. Upload, listagem e download protegido de anexos de solicitações.
13. Notificações relacionadas aos eventos de solicitação.
14. Avaliações de serviços concluídos, com nota, comentário opcional e prevenção de duplicidade.
15. Exibição pública de avaliações visíveis, média e quantidade.
16. Moderação administrativa de avaliações, com justificativa e histórico.
17. Painel administrativo web com dashboard e módulos de profissionais, solicitações e avaliações.
18. Testes automatizados no backend para regras principais dos serviços e inicialização do contexto.
3.2 Limites e itens fora do escopo desta versão
- Pagamentos, cobrança, split, carteira ou retenção de valores dentro da plataforma.
- Chat próprio, chamadas de voz/vídeo ou armazenamento de conversas.
- Rastreamento GPS em tempo real.
- Orçamento automático, leilão de propostas ou precificação garantida.
- Assinaturas, publicidade, comissões automatizadas ou emissão de notas fiscais.
- Verificação documental automatizada ou integração com serviços externos de identidade.
- CRUD administrativo de categorias, gestão genérica de contas de usuários e central de denúncias/suporte: não fazem parte dos módulos administrativos confirmados nesta versão.
- Publicação nas lojas, infraestrutura de produção e operação em escala: dependem de preparação e validação próprias e não são afirmadas por este documento.
4. Papéis e permissões
Papel	Capacidades
Visitante	Criar conta, entrar e utilizar as funcionalidades públicas de consulta. Não pode criar solicitações nem avaliações.
Cliente	Consultar profissionais e categorias; criar e acompanhar suas solicitações; anexar arquivos às próprias solicitações; receber notificações; confirmar conclusão; avaliar solicitações próprias concluídas.
Profissional	Manter o próprio perfil e especialidades; consultar solicitações recebidas; atualizar o andamento das solicitações destinadas a si; receber notificações.
Administrador	Acessar os módulos administrativos de profissionais, solicitações e avaliações; alterar a situação de profissionais; consultar históricos; moderar avaliações.


Cada conta possui um tipo principal: CLIENTE, PROFISSIONAL ou ADMIN. O cadastro público não permite criar ADMIN. A autorização é aplicada no backend, não apenas pela navegação das interfaces.
5. Jornadas principais
5.1 Cliente
1. Criar conta ou autenticar-se.
2. Consultar categorias e pesquisar profissionais disponíveis.
3. Abrir o perfil público e consultar informações e avaliações.
4. Criar solicitação informando profissional, categoria, descrição e local do serviço.
5. Acompanhar o status, histórico e notificações.
6. Quando necessário, anexar imagens à solicitação.
7. Combinar condições comerciais diretamente com o profissional, inclusive por WhatsApp.
8. Após o profissional informar que terminou, confirmar a conclusão.
9. Avaliar o serviço concluído uma única vez.
5.2 Profissional
1. Criar conta profissional e obter perfil inicialmente pendente.
2. Completar os dados profissionais, foto, localização, WhatsApp e categorias.
3. Aguardar a aprovação administrativa para receber solicitações.
4. Consultar solicitações recebidas.
5. Aceitar ou recusar solicitação pendente.
6. Atualizar o andamento conforme as transições permitidas.
7. Informar que o serviço está aguardando confirmação do cliente.
8. Receber notificação quando o cliente confirmar a conclusão.
5.3 Administrador
1. Autenticar-se com conta administrativa ativa.
2. Consultar dashboard.
3. Analisar profissionais pendentes e consultar todos os perfis.
4. Aprovar, suspender ou reativar perfis profissionais, com registro de histórico.
5. Consultar solicitações e seu andamento.
6. Listar avaliações, filtrar por visibilidade, ocultar ou restaurar avaliações e consultar o histórico de moderação.
6. Requisitos funcionais
6.1 Conta e autenticação
- RF-001 — Cadastro: o sistema deve permitir o cadastro público de clientes e profissionais com nome, e-mail, telefone, senha e tipo de conta.
- RF-002 — Restrição de administrador: o cadastro público não deve permitir criação de usuários do tipo ADMIN.
- RF-003 — Login: o sistema deve autenticar usuários por e-mail e senha e emitir token JWT.
- RF-004 — Sessão: o sistema deve disponibilizar os dados do usuário autenticado por endpoint protegido.
- RF-005 — Recuperação de senha: o sistema deve enviar código de recuperação por e-mail e permitir redefinição após validação do código.
- RF-006 — Perfil profissional: o profissional deve poder consultar e editar o próprio perfil, incluindo descrição, WhatsApp, município/UF e categorias.
- RF-007 — Foto profissional: o profissional deve poder enviar foto de perfil por endpoint multipart.
6.2 Categorias e descoberta
- RF-008 — Categorias: o sistema deve disponibilizar a consulta de categorias ativas.
- RF-009 — Busca de profissionais: o sistema deve disponibilizar pesquisa pública de profissionais por filtros de categoria e localização, com paginação.
- RF-010 — Perfil público: o sistema deve permitir consultar o perfil público de um profissional.
- RF-011 — Situação profissional: perfis profissionais devem possuir situação PENDENTE, ATIVO ou SUSPENSO; somente profissionais ativos podem receber novas solicitações.
6.3 Solicitações e acompanhamento
- RF-012 — Criar solicitação: o cliente deve poder criar solicitação informando profissional, categoria, descrição e local do serviço.
- RF-013 — Validar destinatário: a criação deve verificar se o profissional está ativo e oferece a categoria selecionada.
- RF-014 — Recebidas: o profissional deve consultar as solicitações destinadas ao seu perfil.
- RF-015 — Atualizar status: o profissional deve aceitar, recusar e atualizar o andamento conforme as transições permitidas.
- RF-016 — Histórico: o sistema deve registrar o status anterior, status novo, ator, motivo e data dos eventos relevantes.
- RF-017 — Detalhes: participantes autorizados e administradores devem consultar os detalhes da solicitação.
- RF-018 — Cancelamento: cliente e profissional devem poder cancelar somente nos estados autorizados para cada papel, com motivo obrigatório.
- RF-019 — Confirmação: o cliente proprietário deve confirmar conclusão somente quando a solicitação estiver aguardando confirmação.
- RF-020 — Anexos: o cliente proprietário deve poder enviar anexos às próprias solicitações; participantes e administradores autorizados podem consultar e baixar os arquivos.
6.4 Notificações
- RF-021 — Notificações: o sistema deve criar notificações para eventos relevantes da solicitação.
- RF-022 — Listagem: o usuário autenticado deve consultar suas notificações de forma paginada.
- RF-023 — Não lidas: o usuário deve consultar a contagem de notificações não lidas.
- RF-024 — Marcação de leitura: o usuário deve marcar uma notificação própria ou todas as suas notificações não lidas como lidas.
6.5 Avaliações
- RF-025 — Avaliar: o cliente proprietário deve avaliar solicitação concluída com nota de 1 a 5 e comentário opcional.
- RF-026 — Unicidade: o sistema deve impedir mais de uma avaliação por solicitação.
- RF-027 — Perfil público: o perfil do profissional deve exibir média, quantidade e avaliações visíveis.
- RF-028 — Moderação: o administrador deve poder ocultar ou restaurar uma avaliação, informando justificativa.
- RF-029 — Auditoria de moderação: cada alteração de visibilidade deve registrar administrador, visibilidade anterior e nova, motivo e data.
6.6 Administração web
- RF-030 — Dashboard: o painel web deve apresentar a área inicial administrativa.
- RF-031 — Profissionais: o administrador deve consultar profissionais pendentes e todos os perfis, alterar situação e consultar histórico.
- RF-032 — Solicitações: o administrador deve consultar solicitações e filtrar por status.
- RF-033 — Avaliações: o administrador deve listar avaliações, filtrar pela visibilidade, moderar e consultar histórico.
7. Regras de negócio
- RN-001: o backend identifica o usuário autenticado pelo JWT; o cliente não deve poder escolher arbitrariamente o identificador de outro usuário para executar operações próprias.
- RN-002: apenas contas ativas podem realizar operações protegidas que exigem conta ativa.
- RN-003: um perfil profissional é criado inicialmente com situação PENDENTE.
- RN-004: somente profissionais com conta ativa e perfil ATIVO podem receber solicitações.
- RN-005: o profissional deve oferecer a categoria selecionada pelo cliente.
- RN-006: toda solicitação nova inicia com status PENDENTE e registro inicial de histórico.
- RN-007: transições de status são validadas no backend: PENDENTE → ACEITA ou RECUSADA; ACEITA → EM_NEGOCIACAO ou EM_EXECUCAO; EM_NEGOCIACAO → EM_EXECUCAO; EM_EXECUCAO → AGUARDANDO_CONFIRMACAO.
- RN-008: somente o cliente proprietário pode confirmar conclusão, e apenas no estado AGUARDANDO_CONFIRMACAO. A confirmação altera o status para CONCLUIDA.
- RN-009: cliente pode cancelar nos estados PENDENTE, ACEITA e EM_NEGOCIACAO; profissional pode cancelar nos estados ACEITA e EM_NEGOCIACAO.
- RN-010: o cancelamento exige motivo não vazio, registra responsável e motivo, cria histórico e notifica a outra parte.
- RN-011: somente o cliente proprietário pode anexar arquivos à solicitação.
- RN-012: anexos aceitos são JPEG, PNG e WEBP, com tamanho máximo de 5 MB. O formato é identificado pelo conteúdo do arquivo, não apenas pelo nome ou MIME informado pelo cliente.
- RN-013: arquivos são armazenados fora do banco relacional; downloads passam por verificação de autorização.
- RN-014: somente solicitações CONCLUIDAS podem receber avaliação.
- RN-015: cada solicitação pode ter no máximo uma avaliação. A regra é validada pelo serviço e pela restrição de unicidade no banco.
- RN-016: a nota deve ser um número entre 1 e 5; comentário é opcional.
- RN-017: apenas avaliações visíveis entram na listagem pública e no cálculo da média exibida.
- RN-018: moderação exige administrador ativo e motivo válido. Não se permite registrar mudança para a mesma visibilidade.
- RN-019: notificações são acessíveis apenas ao destinatário autenticado; a paginação não pode exceder 50 registros por página.
- RN-020: o fluxo de recuperação utiliza código de seis dígitos, validade de dez minutos, máximo de cinco tentativas e intervalo de 60 segundos entre solicitações. O código é armazenado como hash e invalidado após uso.
- RN-021: a negociação de preço e pagamento ocorre diretamente entre as partes, fora da plataforma.
- RN-022: o WhatsApp é um serviço externo; mensagens e conversas não são controladas nem armazenadas pelo ConectaObra.
8. Requisitos não funcionais
- RNF-001 — Segurança de senha: senhas devem ser armazenadas por hash BCrypt, nunca em texto puro.
- RNF-002 — Autenticação: a API utiliza JWT Bearer; o token de acesso atualmente configurado tem validade de 15 minutos.
- RNF-003 — Autorização: cada operação deve validar identidade, papel e titularidade do recurso no backend.
- RNF-004 — Proteção de arquivos: arquivos devem ser validados por tamanho e assinatura/formato e não devem ser acessíveis por caminho físico público.
- RNF-005 — Segredos: credenciais SMTP, segredo JWT e demais segredos devem ser fornecidos por ambiente/configuração segura, sem serem versionados no repositório.
- RNF-006 — Transporte: ambientes de produção devem utilizar HTTPS.
- RNF-007 — Persistência: dados relacionais são armazenados em PostgreSQL 16, com migrations versionadas pelo Flyway e restrições de integridade.
- RNF-008 — Datas: datas são armazenadas com fuso (TIMESTAMPTZ) e tratadas em UTC no backend.
- RNF-009 — Usabilidade: as interfaces devem apresentar mensagens de validação, estados de carregamento e respostas claras para erros e listas vazias.
- RNF-010 — Manutenibilidade: backend organizado em controllers, services, repositories, DTOs e entidades; mobile organizado por funcionalidades; painel web em React/TypeScript.
- RNF-011 — Testabilidade: regras essenciais do backend devem possuir testes automatizados.
- RNF-012 — Backup: antes da operação em produção, devem ser definidos e testados processos de backup e restauração do PostgreSQL e dos arquivos.
- RNF-013 — Privacidade: coletar e expor apenas dados necessários à finalidade da funcionalidade, com atenção às obrigações da LGPD.
9. Modelo conceitual de dados
As entidades principais são Usuario, PerfilProfissional, CategoriaServico, ProfissionalCategoria, SolicitacaoServico, AnexoSolicitacao, Avaliacao, HistoricoSolicitacao, HistoricoSituacaoProfissional, Notificacao, HistoricoModeracaoAvaliacao e RecuperacaoSenha.

O modelo completo, com colunas, restrições e migrations V1–V7, está descrito em [modelo-dados.md](modelo-dados.md).
10. API REST
A API utiliza o prefixo /api, JSON em UTF-8 e autenticação JWT Bearer para operações protegidas. As rotas implementadas estão descritas em [api-inicial.md](api-inicial.md), que contém métodos HTTP, caminhos, papéis de acesso e exemplos de payload.
11. Arquitetura técnica
11.1 Componentes
- Aplicativo: Flutter/Dart, com serviços HTTP, armazenamento de token e telas separadas por funcionalidade.
- Painel administrativo: React 19, TypeScript e Vite, executado em navegador.
- Backend: Java 21, Spring Boot 3.5.5, Spring Security, JWT, Spring Data JPA e serviços organizados por domínio.
- Banco: PostgreSQL 16, executado em ambiente local por Docker e versionado com Flyway.
- E-mail: SMTP do Gmail para envio de código de recuperação, com credenciais configuradas por variáveis de ambiente.
- Arquivos: armazenamento em diretório configurado pela aplicação, com endpoints protegidos para envio e download.
- Integração externa: abertura do WhatsApp por ação do usuário; não há chat interno nem API de conversas no escopo documentado.
11.2 Fluxo geral
```mermaid
flowchart LR
    M[Aplicativo Flutter] --> API[API REST Spring Boot]
    W[Painel administrativo React] --> API
    API --> DB[(PostgreSQL 16)]
    API --> FS[(Armazenamento de arquivos)]
    API --> SMTP[SMTP para recuperação de senha]
```
11.3 Organização do repositório
ConectaObra/
├── backend/
│   ├── src/main/java/br/com/conectaobra/
│   │   ├── config/
│   │   ├── controller/
│   │   ├── domain/
│   │   │   ├── entity/
│   │   │   └── enums/
│   │   ├── dto/
│   │   ├── exception/
│   │   ├── repository/
│   │   ├── security/
│   │   └── service/
│   ├── src/main/resources/db/migration/
│   └── src/test/java/
├── mobile/
│   └── lib/
│       ├── core/
│       └── features/
├── admin-web/
│   └── src/
│       ├── auth/
│       ├── pages/
│       └── services/
└── docs/
    ├── api-inicial.md
    ├── modelo-dados.md
    └── requisitos.md
12. Situação de validação da versão documentada
12.1 Backend
Em 04/12/2026, a suíte integrada selecionada do backend foi executada com 77 testes aprovados, zero falhas, zero erros e zero testes ignorados. A suíte cobriu inicialização do contexto, autenticação, recuperação de senha, solicitações e anexos, notificações, armazenamento, avaliações e moderação administrativa. O teste SMTP foi executado separadamente, pois realiza envio real de e-mail.
12.2 Painel administrativo web
O comando de build de produção (tsc -b && vite build) foi concluído com sucesso. O Oxlint retornou zero erros e um aviso de react(only-export-components) em src/auth/AuthContext.tsx. Não foram adotados testes automatizados de componentes React nesta etapa.
12.3 Aplicativo Flutter
Os fluxos funcionais principais foram exercitados manualmente durante o desenvolvimento. Nesta etapa de fechamento, não foram adicionados testes automatizados Flutter nem executada uma nova validação de build de produção; portanto, este documento não declara uma nova aprovação de build Flutter.
13. Critérios de aceite da versão
1. O cadastro público cria contas de cliente e profissional, sem permitir cadastro público de administrador.
2. Login e consulta de usuário autenticado funcionam com JWT.
3. A recuperação de senha envia e valida código, aplica expiração, limite de tentativas e uso único.
4. O profissional consegue completar o próprio perfil e depende de aprovação para receber solicitações.
5. O cliente consulta categorias e profissionais e visualiza informações públicas e avaliações visíveis.
6. O cliente cria solicitação para profissional ativo que oferece a categoria selecionada.
7. O profissional consulta solicitações recebidas e atualiza status conforme as transições autorizadas.
8. Cliente e profissional consultam os registros permitidos e recebem notificações de eventos relevantes.
9. O cliente proprietário pode anexar arquivos válidos e participantes/autorizados podem consultá-los.
10. O cliente confirma conclusão somente após o serviço aguardar confirmação.
11. O cliente avalia apenas solicitação concluída, no máximo uma vez por solicitação.
12. A média pública considera apenas avaliações visíveis.
13. O administrador consulta profissionais, solicitações e avaliações no painel web.
14. O administrador altera situação de profissionais e modera avaliações com histórico auditável.
15. Os testes automatizados selecionados do backend passam sem falhas.
16. O painel web compila para produção sem erros de TypeScript ou Vite.
14. Itens de preparação para produção e entrega
Os itens abaixo não devem ser confundidos com funcionalidades já implementadas:
- Definir domínio e HTTPS para a API e o painel.
- Revisar CORS para permitir somente as origens necessárias.
- Configurar segredos JWT, SMTP e demais credenciais no ambiente de implantação.
- Definir armazenamento persistente e política de backup para anexos e fotos.
- Definir rotina de backup e testar restauração do PostgreSQL.
- Revisar políticas de privacidade, termos de uso, retenção e exclusão de dados conforme a LGPD.
- Definir ambientes de homologação e produção, monitoramento e procedimento de atualização.
- Realizar validação final em dispositivos e versões de sistema operacional definidos para publicação.
- Preparar evidências acadêmicas, capturas de tela, diagrama de arquitetura e roteiro de demonstração.
15. Glossário
- API REST: interface HTTP utilizada pelo aplicativo e painel para acessar o backend.
- JWT: token utilizado para autenticação e identificação do usuário nas requisições protegidas.
- MVP: versão mínima viável do produto.
- Flyway: ferramenta de versionamento e execução de migrations do banco.
- E.164: formato internacional padronizado para números telefônicos.
- Perfil profissional: conjunto de informações e especialidades de uma conta profissional.
- Solicitação: registro de um serviço solicitado por cliente a um profissional.
- Moderação: ação administrativa de ocultar ou restaurar avaliação, com justificativa e auditoria.