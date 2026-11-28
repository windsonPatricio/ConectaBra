# ConectaObra — Contrato REST inicial

Base local sugerida: `http://localhost:8080/api` (Android Emulator: `http://10.0.2.2:8080/api`). Em produção, usar HTTPS.

## Convenções
- JSON em UTF-8; datas ISO-8601; identificadores UUID.
- Paginação padrão: `page=0&size=20`, com limite máximo definido no backend.
- Autenticação: `Authorization: Bearer <token>` após implementação de JWT.
- Erros devem usar estrutura padronizada com `timestamp`, `status`, `code`, `message`, `path` e `traceId`, sem stack trace ao cliente.

## Rotas previstas

| Verbo | Rota | Descrição |
|---|---|---|
| POST | `/auth/cadastro` | Cadastro de cliente/profissional |
| POST | `/auth/login` | Login e emissão de token |
| GET | `/auth/me` | Usuário autenticado |
| GET | `/categorias` | Categorias ativas |
| GET | `/profissionais?categoriaId=&municipio=&uf=&notaMinima=&page=&size=` | Pesquisa paginada |
| GET | `/profissionais/{id}` | Perfil público |
| GET | `/profissionais/{id}/avaliacoes` | Avaliações visíveis |
| PUT | `/profissionais/me` | Atualizar perfil do profissional |
| POST | `/solicitacoes` | Criar solicitação |
| GET | `/solicitacoes/minhas` | Solicitações do cliente |
| GET | `/solicitacoes/recebidas` | Solicitações do profissional |
| GET | `/solicitacoes/{id}` | Detalhes para participante/admin |
| PATCH | `/solicitacoes/{id}/status` | Atualização validada de status |
| POST | `/solicitacoes/{id}/confirmar-conclusao` | Cliente confirma conclusão |
| POST | `/solicitacoes/{id}/avaliacao` | Criar avaliação |

## Exemplos de payloads (propostos)

### Criar solicitação
```json
{
  "profissionalId": "UUID",
  "categoriaId": "UUID",
  "descricao": "Instalação de tomadas em dois cômodos.",
  "localAtendimento": {
    "cep": "00000-000",
    "logradouro": "Rua Exemplo",
    "numero": "100",
    "bairro": "Centro",
    "municipio": "Caicó",
    "uf": "RN"
  },
  "anexos": []
}
```

### Atualizar status
```json
{
  "novoStatus": "EM_EXECUCAO",
  "motivo": null
}
```

### Avaliar
```json
{
  "nota": 5,
  "comentario": "Serviço realizado conforme combinado."
}
```

## Regras críticas para o backend
- Não confiar no `clienteId`, `profissionalId` ou papel informado pelo app; derivar o usuário autenticado do token.
- Validar transições de status, participante e titularidade em toda operação.
- Criar histórico na mesma transação de cada mudança de status.
- Impor unicidade da avaliação por solicitação no banco e na camada de serviço.
- A rota de avaliação deve validar `status=CONCLUIDA`.
- O endpoint público de profissional não deve retornar senha, dados privados ou endereço residencial do prestador.
