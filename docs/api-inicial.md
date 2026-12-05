ConectaObra — Documentação da API REST
Versão do documento: 2.0
Data de atualização: 04/12/2026
Status: Referência da API implementada no backend
Backend: Java 21, Spring Boot 3.5.5, Spring Security, Spring Data JPA
Banco de dados: PostgreSQL 16
Este documento substitui o contrato REST inicial. As rotas e os campos descritos abaixo refletem os controllers, DTOs e serviços identificados no código-fonte do ConectaObra. A documentação não representa uma garantia de publicação em ambiente de produção.

1. Endereço e convenções
A API utiliza o prefixo /api.
- Ambiente local: http://localhost:8080/api.
- Emulador Android: normalmente http://10.0.2.2:8080/api, conforme a configuração de rede do ambiente local.
- Produção: utilizar HTTPS e configurar o endereço correspondente no aplicativo e no painel administrativo.
- Formato de dados: JSON em UTF-8, exceto uploads, que utilizam multipart/form-data.
- Identificadores: UUID.
- Datas: valores temporais com fuso/offset, serializados em formato ISO-8601.
- Paginação: endpoints paginados aceitam os parâmetros page e size do Spring Data. Os valores padrão podem ser definidos individualmente nos controllers.
- Autenticação: token JWT enviado no cabeçalho Authorization: Bearer <token>.
O token é emitido após cadastro ou login. No estado atual da configuração, o token de acesso usa assinatura HS256 e validade de 15 minutos. O cliente deve tratar respostas de não autorizado e solicitar novo login quando a sessão expirar.
2. Papéis de usuário
Papel	Uso principal
CLIENTE	Pesquisar profissionais, abrir solicitações, acompanhar serviços, anexar arquivos, confirmar conclusão e avaliar.
PROFISSIONAL	Manter o perfil profissional, receber solicitações, atualizar seu andamento e acompanhar notificações.
ADMIN	Acessar os endpoints administrativos de profissionais, solicitações e moderação de avaliações.


O cadastro público aceita contas CLIENTE e PROFISSIONAL. A criação de administradores não é permitida pelo endpoint público de cadastro.
3. Autenticação e recuperação de senha
Base: /api/auth.
Método	Rota	Acesso	Finalidade
POST	/cadastro	Público	Cadastrar cliente ou profissional e emitir token.
POST	/login	Público	Autenticar por e-mail e senha e emitir token.
GET	/me	JWT	Retornar os dados do usuário autenticado.
POST	/recuperacao-senha/solicitar	Público	Solicitar código de recuperação por e-mail.
POST	/recuperacao-senha/redefinir	Público	Validar o código e cadastrar nova senha.


3.1 Cadastro
POST /api/auth/cadastro

Exemplo de corpo:
{
  "nome": "Maria da Silva",
  "email": "maria@exemplo.com",
  "telefone": "84999999999",
  "senha": "SenhaSegura123!",
  "tipo": "CLIENTE"
}
tipo deve ser CLIENTE ou PROFISSIONAL. O backend normaliza o e-mail, verifica duplicidade, aplica hash à senha e emite um JWT. Para contas profissionais, cria também um perfil com situação inicial PENDENTE.
3.2 Login
POST /api/auth/login
{
  "email": "maria@exemplo.com",
  "senha": "SenhaSegura123!"
}
3.3 Recuperação
POST /api/auth/recuperacao-senha/solicitar
{
  "email": "maria@exemplo.com"
}
POST /api/auth/recuperacao-senha/redefinir
{
  "email": "maria@exemplo.com",
  "codigo": "123456",
  "novaSenha": "OutraSenha123!"
}
O fluxo gera código numérico de seis dígitos, com validade de dez minutos, limite de cinco tentativas e intervalo mínimo de 60 segundos entre solicitações para a mesma conta. O código é armazenado como hash e só pode ser utilizado uma vez. A resposta da solicitação não deve revelar se um e-mail está cadastrado.
4. Categorias e profissionais públicos
Método	Rota	Acesso	Finalidade
GET	/api/categorias	Público	Listar categorias ativas.
GET	/api/profissionais	Público	Pesquisar profissionais por filtros e paginação.
GET	/api/profissionais/{id}	Público	Consultar o perfil público de um profissional.


A busca de profissionais oferece filtros associados a categoria, município, UF e avaliação mínima, além de paginação, conforme os parâmetros definidos no controller. O perfil público deve apresentar somente informações destinadas à consulta pública.
5. Perfil profissional autenticado
Base: /api/perfil-profissional.
Método	Rota	Acesso	Finalidade
GET	/me	Profissional autenticado	Consultar o próprio perfil profissional.
PATCH	/me	Profissional autenticado	Atualizar dados do próprio perfil e especialidades.
POST	/me/foto	Profissional autenticado	Enviar ou atualizar a foto do perfil (multipart/form-data).


O perfil contém dados profissionais, como descrição, WhatsApp, município/UF, foto, situação e categorias associadas. A situação do perfil é administrada separadamente. Um perfil pendente ou suspenso não pode receber solicitações como um perfil ativo.
6. Solicitações de serviço
Base: /api/solicitacoes.
Método	Rota	Acesso	Finalidade
POST	/	Cliente	Criar solicitação para profissional e categoria.
GET	/minhas	Cliente	Listar solicitações do cliente autenticado.
GET	/recebidas	Profissional	Listar solicitações destinadas ao profissional autenticado.
GET	/{id}	Participante ou administrador	Consultar detalhes da solicitação.
PATCH	/{id}/status	Profissional destinatário	Atualizar status conforme as transições permitidas.
POST	/{id}/confirmar-conclusao	Cliente proprietário	Confirmar a conclusão informada pelo profissional.
GET	/{id}/historico	Participante ou administrador	Consultar histórico de alterações.
PATCH	/{id}/cancelar	Participante autorizado	Cancelar solicitação, informando motivo.
POST	/{id}/anexos	Cliente proprietário	Enviar anexo (multipart/form-data).
GET	/{id}/anexos	Participante ou administrador	Listar anexos da solicitação.
GET	/{id}/anexos/{anexoId}/arquivo	Participante ou administrador	Baixar o arquivo anexado.


6.1 Criar solicitação
POST /api/solicitacoes
{
  "profissionalId": "UUID_DO_PERFIL_PROFISSIONAL",
  "categoriaId": "UUID_DA_CATEGORIA",
  "descricao": "Instalação de tomadas em dois cômodos.",
  "localServico": "Rua Exemplo, 100, Centro, Nova Cruz/RN"
}
A descrição aceita até 5.000 caracteres e localServico até 1.000 caracteres. O cliente deve estar ativo; o profissional deve estar ativo e com perfil na situação ATIVO; a categoria deve estar ativa e associada ao profissional. Uma solicitação criada começa em PENDENTE, gera histórico inicial e notifica o profissional.
6.2 Atualizar status
PATCH /api/solicitacoes/{id}/status
{
  "status": "ACEITA",
  "motivo": "Solicitação aceita para avaliação do serviço."
}
Transições permitidas:
Status atual	Próximos status permitidos
PENDENTE	ACEITA, RECUSADA
ACEITA	EM_NEGOCIACAO, EM_EXECUCAO
EM_NEGOCIACAO	EM_EXECUCAO
EM_EXECUCAO	AGUARDANDO_CONFIRMACAO
AGUARDANDO_CONFIRMACAO	A conclusão é confirmada pelo cliente em endpoint próprio.
CONCLUIDA, RECUSADA, CANCELADA	Sem transições de andamento adicionais.


O motivo, quando enviado, é normalizado e limitado a 1.000 caracteres.
6.3 Confirmar conclusão
POST /api/solicitacoes/{id}/confirmar-conclusao

A operação não exige corpo específico. Só o cliente proprietário, com conta ativa, pode confirmar uma solicitação no estado AGUARDANDO_CONFIRMACAO. O backend altera o estado para CONCLUIDA, registra histórico e notifica o profissional.
6.4 Cancelar
PATCH /api/solicitacoes/{id}/cancelar
{
  "motivo": "O cliente não precisa mais do serviço."
}
O motivo é obrigatório, não pode ser vazio e aceita até 1.000 caracteres. O cliente pode cancelar nos estados PENDENTE, ACEITA e EM_NEGOCIACAO. O profissional destinatário pode cancelar nos estados ACEITA e EM_NEGOCIACAO. O cancelamento registra responsável, motivo, histórico e notifica a outra parte.
6.5 Anexos
O envio usa multipart/form-data. O backend aceita imagens JPEG, PNG e WEBP, verifica a assinatura do conteúdo do arquivo e limita o tamanho a 5 MB. Os arquivos são gravados no diretório configurado no backend, fora do banco relacional. A rota de download verifica a participação do usuário na solicitação ou seu papel administrativo.
7. Avaliações
Base: /api/avaliacoes.
Método	Rota	Acesso	Finalidade
POST	/solicitacoes/{solicitacaoId}	Cliente proprietário	Criar avaliação de solicitação concluída.
GET	/solicitacoes/{solicitacaoId}	Participante ou administrador	Consultar se a solicitação já foi avaliada e obter a avaliação.
GET	/profissional/{profissionalId}	Público	Consultar avaliações visíveis, média e quantidade.


7.1 Criar avaliação
POST /api/avaliacoes/solicitacoes/{solicitacaoId}
{
  "nota": 5,
  "comentario": "Serviço realizado conforme combinado."
}
A nota é obrigatória e deve estar entre 1 e 5. O comentário é opcional e aceita até 2.000 caracteres. Somente o cliente proprietário de uma solicitação CONCLUIDA pode avaliar, e cada solicitação admite no máximo uma avaliação. A unicidade também é protegida no banco.
7.2 Consulta pública
GET /api/avaliacoes/profissional/{profissionalId}?page=0&size=5

Retorna avaliações visíveis, média e quantidade de avaliações visíveis. Avaliações ocultadas pela administração não entram na listagem pública nem no cálculo da média.
8. Notificações
Base: /api/notificacoes.
Método	Rota	Acesso	Finalidade
GET	/	JWT	Listar notificações do usuário autenticado.
GET	/nao-lidas/contagem	JWT	Contar notificações não lidas.
PATCH	/{id}/ler	JWT	Marcar uma notificação própria como lida.
PATCH	/ler-todas	JWT	Marcar todas as notificações próprias como lidas.


A listagem aceita paginação. O tamanho máximo permitido pelo serviço é 50 registros por página. A operação de leitura individual só encontra notificações pertencentes ao usuário autenticado. Usuários inativos não podem consultar ou atualizar notificações.
9. Administração
Os endpoints administrativos exigem identidade e autorização de administrador. O serviço também valida que a conta administrativa esteja ativa.
9.1 Profissionais
Base: /api/admin/profissionais.
Método	Rota	Finalidade
GET	/pendentes	Listar perfis profissionais pendentes.
GET	/todos	Listar perfis profissionais.
PATCH	/{id}/situacao	Alterar situação do perfil profissional.
GET	/{id}/historico	Consultar histórico de situação do perfil.


9.2 Solicitações
Método	Rota	Finalidade
GET	/api/admin/solicitacoes	Listar solicitações para administração, com filtro opcional por status e paginação.


O detalhe e o histórico de uma solicitação também podem ser consultados por administrador nas rotas gerais de solicitações, conforme as permissões implementadas no serviço.
9.3 Moderação de avaliações
Base: /api/admin/avaliacoes.
Método	Rota	Finalidade
GET	/	Listar avaliações; filtro opcional visivel e paginação.
PATCH	/{id}/visibilidade	Ocultar ou restaurar avaliação, com justificativa.
GET	/{id}/historico	Consultar auditoria de moderação.


Exemplo de corpo para moderação:
{
  "visivel": false,
  "motivo": "Conteúdo inadequado às regras da plataforma."
}
O motivo é obrigatório, não pode ser vazio e aceita até 1.000 caracteres. Não é permitido solicitar novamente a visibilidade que a avaliação já possui. Cada mudança registra administrador, estado anterior, estado novo, motivo e data.
O painel administrativo implementado contempla dashboard, profissionais, solicitações e avaliações. Não há, na versão documentada, endpoints administrativos de CRUD de categorias, gestão genérica de usuários ou central de denúncias/suporte.

10. Respostas e erros
Os controllers utilizam DTOs para entrada e saída, evitando expor diretamente as entidades JPA. Os erros de validação e de regra de negócio são tratados pelo backend e retornam códigos HTTP apropriados. Entre os códigos utilizados pelas regras implementadas estão:
Código	Significado geral
200	Consulta ou atualização concluída.
201	Recurso criado, quando definido pelo controller.
400	Dados inválidos ou regra de entrada não atendida.
401	Ausência ou invalidade de autenticação.
403	Usuário autenticado sem permissão ou conta inativa.
404	Recurso não encontrado ou não pertencente ao usuário, conforme a operação.
409	Conflito de estado, duplicidade ou transição não permitida.


O formato exato do corpo de erro é definido pelo ApiExceptionHandler e pelo ApiErrorResponse do backend. Clientes não devem depender de stack traces nem de mensagens internas.
11. Configuração e segurança
As credenciais de SMTP são fornecidas por variáveis de ambiente (MAIL_USERNAME e MAIL_PASSWORD). A configuração de upload usa o diretório definido pela propriedade app.upload.solicitacoes.diretorio. O segredo JWT e demais configurações sensíveis também devem permanecer fora do código-fonte versionado.

Em produção, utilizar HTTPS, segredos fortes e exclusivos, CORS restrito aos domínios autorizados, diretórios de upload sem acesso público direto e política de backup. Não inserir senhas, tokens ou chaves reais em exemplos, documentação ou commits.
12. Referência de implementação
A fonte de verdade para alterações futuras é o código dos controllers, DTOs, services, SecurityConfig, migrations Flyway e testes automatizados do backend. Ao alterar uma rota ou contrato, atualizar este documento na mesma mudança de versão.