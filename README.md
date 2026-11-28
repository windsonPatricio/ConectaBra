# ConectaObra — Projeto inicial

Este repositório contém a documentação inicial e um esqueleto executável para o aplicativo mobile e a API.

## Decisões do produto
- Mobile Android e iOS com Flutter.
- Segmento: construção, reformas e manutenção.
- Backend: Java 21 + Spring Boot 3.5.5.
- Banco: PostgreSQL 16.
- Pagamento combinado diretamente entre cliente e profissional, fora do app.
- Contato comercial via WhatsApp externo; o app registra a solicitação e o andamento, não as conversas.

## Conteúdo
- `docs/requisitos.md`: requisitos funcionais, não funcionais, regras de negócio, escopo e critérios de aceite.
- `docs/modelo-dados.md`: modelo lógico inicial do banco.
- `docs/api-inicial.md`: rotas e payloads propostos.
- `backend/`: projeto Maven com endpoint de saúde inicial.
- `mobile/`: projeto Flutter com tela inicial e cliente HTTP básico.

## Pré-requisitos
- JDK 21 e Maven 3.9+ (ou compatível).
- Flutter SDK instalado e configurado.
- Docker Desktop com Docker Compose.

## Subir o banco local
Na raiz do projeto:

```bash
docker compose up -d postgres
```

As credenciais padrão do Compose são apenas para desenvolvimento local. Altere-as e use um gerenciador de segredos antes de qualquer ambiente compartilhado/produção.

## Executar o backend

```bash
cd backend
mvn spring-boot:run
```

Teste a API em `http://localhost:8080/api/health`. Resposta esperada:

```json
{"application":"conectaobra-api","status":"UP"}
```

## Executar o Flutter

```bash
cd mobile
flutter pub get
flutter run
```

No Android Emulator, a URL padrão `http://10.0.2.2:8080/api` acessa o backend executado no computador. Em aparelho físico, informe o IP local do computador:

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.0.10:8080/api
```

No iOS Simulator, normalmente pode-se usar `http://localhost:8080/api` via `--dart-define`. Ajustes de rede/ATS e permissões devem ser revisados nas configurações nativas antes dos testes finais.

## Próximos passos técnicos
1. Validar regras de negócio e permissões.
2. Criar migrations do PostgreSQL com Flyway e trocar `ddl-auto=update` por `validate`.
3. Implementar cadastro/login, hash de senha, JWT e autorização por papéis.
4. Implementar entidades, repositórios, serviços e endpoints de categorias/profissionais.
5. Implementar solicitações, máquina de estados, histórico e anexos.
6. Implementar deep link para WhatsApp, confirmação de conclusão e avaliações.
7. Criar testes unitários, integração, segurança e testes de interface.

**Atenção:** este pacote é um ponto de partida. A autenticação, autorização, CRUDs, upload, notificações, migrations e controles de produção ainda não estão implementados. Não publicar nem usar com dados reais antes de concluir essas etapas.
