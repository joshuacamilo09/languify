# Languify: backend

> API de conversação e tradução por voz em tempo real. Duas pessoas falam cada uma na sua língua e o Languify traduz, ao vivo, por texto e por voz, com um agente de IA que entende o contexto da conversa.

**Java 21 · Spring Boot 3.5 · PostgreSQL 16 + PostGIS · Redis · WebSocket/STOMP · Spring AI · Resilience4j · Flyway · Testcontainers · Docker · Prometheus/Grafana**

---

## Índice

1. [Funcionalidades](#1-funcionalidades)
2. [Arquitetura](#2-arquitetura)
3. [Como correr](#3-como-correr)
4. [Configuração](#4-configuração)
5. [API REST](#5-api-rest)
6. [Tempo real (WebSocket)](#6-tempo-real-websocket)
7. [O fluxo de uma mensagem](#7-o-fluxo-de-uma-mensagem)
8. [Segurança](#8-segurança)
9. [Escalabilidade e resiliência](#9-escalabilidade-e-resiliência)
10. [Observabilidade](#10-observabilidade)
11. [Testes](#11-testes)
12. [Deploy](#12-deploy)
13. [Estrutura do código](#13-estrutura-do-código)
14. [Decisões técnicas (ADRs)](#14-decisões-técnicas-adrs)

---

## 1. Funcionalidades

| | |
|---|---|
| **Conversa remota em tempo real** | Duas pessoas, cada uma no seu telemóvel. Cada mensagem chega já traduzida por WebSocket, com estado online, indicação "a escrever" e confirmação de leitura. |
| **Modo cara-a-cara** | Um só telemóvel partilhado. O segundo participante é um convidado sem conta. |
| **Voz** | Upload de áudio → validação por *magic bytes* → transcrição (Whisper) → tradução → entrega. |
| **Tradução resiliente** | DeepL, LibreTranslate ou LLM, com fallback automático, circuit breakers e cache em Redis. |
| **Agente contextual** | Tradução que tem em conta a conversa, explicação de calão e de notas culturais, sugestões de resposta e resumos (Spring AI). |
| **Mapa e histórico** | Conversas no mapa com clusters (PostGIS) e pesquisa full-text no histórico. |
| **Conta e privacidade** | Email/password, Google e Apple. Exportação de dados e eliminação de conta (RGPD + App Store). |
| **Push** | Notificações FCM para quem está offline. |

---

## 2. Arquitetura

```mermaid
flowchart LR
    subgraph Clientes
        A[App Flutter<br/>iOS / Android]
    end

    subgraph API["Languify API (N instâncias)"]
        REST[REST /api/v1]
        WS[WebSocket /ws<br/>STOMP]
        SVC[Serviços de domínio<br/>auth · conversation · translation<br/>speech · agent · location]
    end

    A -- HTTPS + JWT --> REST
    A -- WSS + JWT --> WS
    REST --> SVC
    WS --> SVC

    SVC --> PG[(PostgreSQL<br/>+ PostGIS)]
    SVC --> R[(Redis<br/>cache · presença ·<br/>rate limit · pub/sub)]
    R -. eventos entre instâncias .-> WS

    SVC --> DEEPL[DeepL / LibreTranslate]
    SVC --> WHISPER[Whisper STT]
    SVC --> LLM[LLM<br/>OpenAI / Groq / Ollama]
    SVC --> FCM[Firebase Cloud Messaging]
    SVC --> OSM[Nominatim<br/>OpenStreetMap]
```

É um **monólito modular**: um só deployable, dividido em módulos por funcionalidade que comunicam por serviços e **eventos de domínio** (ver [ADR 0001](docs/adr/0001-monolito-modular.md)). A API é **stateless** (sem sessões HTTP), por isso podem correr várias instâncias atrás de um load balancer. O estado partilhado vive no PostgreSQL e no Redis.

---

## 3. Como correr

### Pré-requisitos
- **Docker Desktop**: é a única coisa obrigatória para a opção A.
- **Java 21**, para correr a API fora do Docker ou os testes (`brew install openjdk@21` ou IntelliJ → Download JDK → Temurin 21).

### Passo 0: configuração
```bash
cd backend
cp .env.example .env
# Gera um segredo e cola-o em JWT_SECRET= no .env:
openssl rand -base64 48
```
Sem mais nada, a app funciona em **modo de desenvolvimento**: tradução e voz "mock", agente desligado. Para traduções a sério, põe uma chave grátis do DeepL em `DEEPL_API_KEY`.

### Opção A: tudo em Docker (o mais simples)
```bash
docker compose up -d --build
# API:     http://localhost:8080
# Swagger: http://localhost:8080/swagger-ui.html
# Health:  http://localhost:8080/actuator/health
```

### Opção B: só a BD e o Redis em Docker, API no IntelliJ (melhor para programar)
```bash
docker compose up -d postgres redis
./mvnw spring-boot:run          # ou ▶️ na classe LanguifyApplication
```

### Extras opcionais
```bash
# Tradução open source local (grátis). Depois põe LIBRETRANSLATE_URL=http://localhost:5000 no .env
docker compose --profile translation up -d libretranslate

# Prometheus (http://localhost:9090) + Grafana (http://localhost:3000, admin/admin)
docker compose --profile observability up -d
```

### Experimentar em 1 minuto (curl)
```bash
# Registar
curl -s -X POST localhost:8080/api/v1/auth/register -H 'Content-Type: application/json' \
  -d '{"name":"Ana","email":"ana@demo.dev","password":"password123","nativeLanguage":"pt-PT"}'

# Guarda o accessToken da resposta e:
TOKEN=...
curl -s localhost:8080/api/v1/users/me -H "Authorization: Bearer $TOKEN"
```
Ou usa o **Swagger**: botão *Authorize* → cola o `accessToken`.

---

## 4. Configuração

Toda a configuração sensível vem de **variáveis de ambiente** (ou do `.env`). Nada de segredos no código.

| Variável | Para quê | Default |
|---|---|---|
| `JWT_SECRET` | **Obrigatória.** Chave HMAC (Base64, ≥ 32 bytes) | - |
| `DB_URL` / `DB_USER` / `DB_PASSWORD` | PostgreSQL | `localhost:5433/languify` |
| `REDIS_HOST` / `REDIS_PORT` | Redis | `localhost:6379` |
| `TRANSLATION_PROVIDERS` | Ordem dos tradutores | `llm,deepl,libretranslate,mock` |
| `DEEPL_API_KEY` | DeepL (grátis até 500k caracteres/mês) | - |
| `LIBRETRANSLATE_URL` | LibreTranslate (ex.: local em Docker) | - |
| `STT_PROVIDER` | `mock` ou `whisper` | `mock` |
| `STT_BASE_URL` / `STT_API_KEY` / `STT_MODEL` | Whisper (OpenAI, Groq, local) | OpenAI / `whisper-1` |
| `AGENT_ENABLED` | Liga o agente contextual | `false` |
| `LLM_BASE_URL` / `LLM_API_KEY` / `LLM_MODEL` | Modelo de linguagem (compatível OpenAI) | OpenAI / `gpt-4o-mini` |
| `GOOGLE_CLIENT_IDS` / `APPLE_CLIENT_IDS` | Login social (vazio = desligado) | - |
| `GEOCODING_ENABLED` / `GEOCODING_USER_AGENT` | Cidade/país via OpenStreetMap | `false` |
| `FCM_ENABLED` / `FCM_CREDENTIALS_FILE` | Push notifications | `false` |
| `CORS_ALLOWED_ORIGINS` | Origens web permitidas | `http://localhost:*` |
| `SPRING_PROFILES_ACTIVE` | `dev` ou `prod` | `dev` |

> 💡 **Agente grátis em local**: instala o [Ollama](https://ollama.com), corre `ollama pull llama3.1` e define `AGENT_ENABLED=true`, `LLM_BASE_URL=http://localhost:11434`, `LLM_API_KEY=ollama`, `LLM_MODEL=llama3.1`.

---

## 5. API REST

Base: `/api/v1`. Erros sempre em **ProblemDetail** (RFC 9457):
```json
{ "status": 404, "title": "Not Found", "detail": "Conversa não encontrada", "code": "not_found" }
```
Documentação interativa completa em **`/swagger-ui.html`**.

### Autenticação (públicas)
| Método | Rota | Descrição |
|---|---|---|
| POST | `/auth/register` | Criar conta (email, password, língua) → tokens |
| POST | `/auth/login` | Login → tokens |
| POST | `/auth/refresh` | Novo par de tokens (rotação) |
| POST | `/auth/logout` | Revoga o refresh token |
| POST | `/auth/google` | Login com o ID token do Google |
| POST | `/auth/apple` | Login com o identity token da Apple |
| GET | `/languages` | Línguas suportadas |

### Utilizador
| Método | Rota | Descrição |
|---|---|---|
| GET / PATCH | `/users/me` | Ver / editar perfil |
| GET / PUT | `/users/me/settings` | Ver / editar definições |
| GET | `/users/search?q=` | Procurar pessoas (nome ou email exato) |
| GET | `/users/me/export` | Exportar todos os dados (RGPD) |
| DELETE | `/users/me` | Apagar conta |
| POST / DELETE | `/devices` | Registar / remover dispositivo para push |

### Conversas e mensagens
| Método | Rota | Descrição |
|---|---|---|
| GET | `/conversations?page=&size=[&type&q]` | As minhas conversas, com última mensagem, não lidas e `messageCount`. `type`: `REMOTE` ou `FACE_TO_FACE`. `q` pesquisa por pessoa, cidade, país ou língua ("espanhol", "Español", "es") |
| POST | `/conversations/remote` | Conversa com outro utilizador (201, ou 200 se já existir) |
| POST | `/conversations/face-to-face` | Conversa cara-a-cara com um convidado |
| GET | `/conversations/{id}` | Detalhe |
| POST | `/conversations/{id}/end` | Terminar |
| PATCH | `/conversations/{id}/participants/{participantId}` | Mudar a língua de um dos lados (só cara-a-cara) |
| POST | `/conversations/{id}/read` | Marcar como lida |
| DELETE | `/conversations/{id}` | Apagar (só o criador) |
| GET | `/conversations/{id}/messages?before=&limit=` | Mensagens (paginação por cursor) |
| POST | `/conversations/{id}/messages` | Enviar texto |
| POST | `/conversations/{id}/messages/audio` | Enviar voz (multipart `file`) |
| GET | `/messages/search?q=` | Pesquisa full-text no histórico |
| POST | `/translate` | Tradução avulsa |

### Agente contextual
| Método | Rota | Descrição |
|---|---|---|
| GET | `/agent/status` | Se o agente está ativo |
| POST | `/messages/{id}/explanation` | Explicar uma mensagem: `explanation`, `terms[]` (expressão → significado) e `culturalNote` |
| GET | `/conversations/{id}/suggestions` | 3 sugestões de resposta |
| POST / GET | `/conversations/{id}/summary` | Gerar / ler o resumo (`summary` + `pending[]`) |

### Mapa
| Método | Rota | Descrição |
|---|---|---|
| GET | `/map/clusters?minLat&minLng&maxLat&maxLng&zoom[&type&q]` | Clusters na área visível (cada um com o seu `bounds`) |
| GET | `/map/conversations?minLat&minLng&maxLat&maxLng[&type&q]` | As conversas de um cluster (cartão do mapa) |
| GET | `/map/nearby?lat&lng&radiusKm` | Conversas num raio |
| GET | `/map/stats` | Conversas, mensagens, países e línguas |

### Admin
| Método | Rota | Descrição |
|---|---|---|
| GET | `/admin/users` | Lista de utilizadores (só `ADMIN`) |

---

## 6. Tempo real (WebSocket)

Endpoint: `ws://host:8080/ws` (WebSocket puro, protocolo **STOMP 1.2**).

**1. Ligar:** frame `CONNECT` com o header `Authorization: Bearer <accessToken>`.

**2. Subscrever:**
| Destino | Recebe |
|---|---|
| `/topic/conversations/{id}` | Eventos da conversa (só para participantes) |
| `/user/queue/events` | Eventos pessoais (ex.: convite para conversa) |
| `/user/queue/errors` | Erros dos envios por WebSocket |

**3. Enviar:**
| Destino | Corpo |
|---|---|
| `/app/conversations/{id}/messages` | `{ "text": "...", "speakerParticipantId": null }` |
| `/app/conversations/{id}/typing` | `{ "typing": true }` |
| `/app/presence/ping` | (vazio), a cada 30 s para continuar online |

**Formato dos eventos:**
```json
{ "type": "MESSAGE_CREATED", "conversationId": "…", "data": { …MessageResponse… } }
```
Tipos: `MESSAGE_CREATED`, `TYPING`, `READ`, `CONVERSATION_ENDED`, `CONVERSATION_CREATED`.

---

## 7. O fluxo de uma mensagem

```mermaid
sequenceDiagram
    participant App as App da Ana
    participant API as API (instância A)
    participant DB as PostgreSQL
    participant TR as DeepL
    participant R as Redis pub/sub
    participant API2 as API (instância B)
    participant Ben as App do Ben

    App->>API: STOMP SEND /app/conversations/42/messages
    API->>DB: (tx leitura) é participante? línguas? contexto?
    API->>TR: traduz pt-PT → en-US (retry + circuit breaker)
    TR-->>API: "Hello, how are you?"
    API->>DB: (tx escrita) INSERT message
    API->>R: PUBLISH languify:realtime (depois do commit)
    R-->>API: evento
    R-->>API2: evento
    API-->>App: MESSAGE_CREATED (confirmação)
    API2-->>Ben: MESSAGE_CREATED
    Note over API: Se o Ben estiver offline → push FCM (@Async)
```

Pontos-chave:
- **Nenhuma transação fica aberta durante a tradução** ([ADR 0006](docs/adr/0006-transacoes-fora-de-chamadas-http.md)).
- O WebSocket e o push são disparados por **eventos de domínio depois do commit** (`@TransactionalEventListener(AFTER_COMMIT)`). Ninguém recebe uma mensagem que não chegou a ser guardada.
- Se todos os tradutores falharem, a mensagem segue com o texto original (`provider: "none"`).

---

## 8. Segurança

- **JWT de 15 min + refresh token rotativo** guardado em hash, com **deteção de reutilização** que revoga todas as sessões ([ADR 0003](docs/adr/0003-jwt-refresh-rotativo.md)).
- **Segredos só em variáveis de ambiente.** A app recusa arrancar com um `JWT_SECRET` fraco.
- **Autorização por participação**: nenhum endpoint aceita o id do utilizador no URL, porque vem sempre do token (`@CurrentUserId`). Quem não participa numa conversa recebe **404** (não revelamos que existe). O WebSocket valida o token no `CONNECT` e a participação em cada `SUBSCRIBE`.
- **Passwords** em BCrypt. O login compara sempre um hash, mesmo quando o email não existe, para não revelar pelo tempo de resposta que contas existem.
- **Login social** validado no servidor: assinatura (JWKS), issuer e audience.
- **Rate limiting** em Redis: 20 pedidos/min por IP nas rotas de auth, 300/min por utilizador na API e 30/hora ao agente de IA.
- **Uploads de áudio** validados pelos *magic bytes*, com nome reescrito e limite de tamanho.
- **Prompt injection**: o texto dos utilizadores vai delimitado e é tratado como dados nos prompts do agente.
- **RGPD**: localização só com consentimento e arredondada a ~100 m, exportação e eliminação de dados.
- **Container** sem root e com imagem só JRE.

---

## 9. Escalabilidade e resiliência

- **Stateless + Redis pub/sub** → corre N instâncias; o tempo real funciona entre instâncias ([ADR 0004](docs/adr/0004-websocket-redis-pubsub.md)).
- **Virtual threads (Java 21)**: milhares de pedidos à espera de APIs externas sem esgotar threads.
- **Transações curtas** → o pool de ligações à BD não é o gargalo.
- **Resilience4j**: retry + circuit breaker por fornecedor externo.
- **Cache de traduções** em Redis (7 dias).
- **Índices**: GiST (geo), GIN (full-text e trigramas), compostos para paginação por cursor.
- **Batch fetching** do Hibernate (evita N+1) e `open-in-view` desligado.
- **Graceful shutdown**: os pedidos em curso terminam antes de a instância desligar.

Teste de carga com k6 em [`load-tests/messages.js`](load-tests/messages.js):
```bash
k6 run load-tests/messages.js
```

---

## 10. Observabilidade

- `/actuator/health` (com probes `liveness`/`readiness` para Kubernetes), `/actuator/prometheus`.
- **Métricas próprias**: `languify.translation.latency{provider}`, `languify.translation.failures`, `languify.translation.cache.hits`, `languify.messages.sent{input,provider}`, `languify.speech.latency`, `languify.websocket.sessions`.
- **Dashboard Grafana** pronto em `docker/grafana/dashboards/languify.json` (carregado automaticamente).
- **Logs JSON** (formato ECS) em produção, com **`X-Request-Id`** em cada pedido e em cada linha de log.

---

## 11. Testes

```bash
./mvnw verify          # todos os testes + relatório de cobertura
open target/site/jacoco/index.html
```

| Tipo | O que cobre |
|---|---|
| **Integração** (Testcontainers: PostGIS + Redis reais) | Auth completa (rotação, reutilização, logout), autorização de conversas, fluxo de mensagens, modo cara-a-cara, voz, pesquisa full-text, RGPD, WebSocket ponta a ponta |
| **Unitários** | Fallback e cache da tradução, contrato HTTP do DeepL (`MockRestServiceServer`), validador de áudio, línguas |

> Os testes de integração precisam do Docker a correr. Sem Docker são saltados, não falham.

**Contra a API a correr** (Docker ou `spring-boot:run`):
```bash
./scripts/smoke-test.sh            # ~50 verificações de ponta a ponta (curl + jq)
source scripts/demo-users.sh       # cria Ana, Ben e uma conversa para testares à mão com curl
```

---

## 12. Deploy

A imagem é construída pelo CI (`.github/workflows/backend.yml`) e publicada no GitHub Container Registry. Em qualquer servidor com Docker:

```bash
docker run -d -p 8080:8080 --env-file .env -e SPRING_PROFILES_ACTIVE=prod \
  ghcr.io/<o-teu-utilizador>/languify-backend:latest
```

Em produção (`prod`): logs JSON, métricas na porta 8081 (não expor à internet), sem o tradutor `mock`. Opções baratas: um VPS (Hetzner) com este `docker-compose.yml` + Caddy para HTTPS, ou Fly.io/Railway com Postgres e Redis geridos.

---

## 13. Estrutura do código

```
src/main/java/com/joshuacamilo/languify
├── LanguifyApplication.java
├── common/          # transversal
│   ├── config/      #   relógio, OpenAPI, MVC
│   ├── error/       #   ApiException + handler global (ProblemDetail)
│   ├── ratelimit/   #   limitador Redis + filtro
│   ├── security/    #   Spring Security, JWT, @CurrentUserId
│   └── web/         #   paginação, X-Request-Id
├── auth/            # registo, login, refresh rotativo, Google/Apple
├── user/            # perfil, definições, pesquisa, RGPD, admin
├── language/        # línguas suportadas (BCP-47 ↔ DeepL ↔ ISO)
├── conversation/    # conversas, participantes, mensagens (o pipeline)
├── translation/     # serviço + fornecedores (DeepL, LibreTranslate, LLM, mock)
├── speech/          # validação de áudio + STT (Whisper, mock)
├── realtime/        # WebSocket/STOMP, Redis pub/sub, presença
├── agent/           # Spring AI: explicar, sugerir, resumir
├── location/        # geocodificação, mapa (PostGIS)
└── notification/    # dispositivos + push (FCM)

src/main/resources
├── application.yml (+ -dev, -prod)
├── db/migration/    # Flyway: V1 esquema, V2 índices
└── prompts/         # prompts de sistema do agente
```

---

## 14. Decisões técnicas (ADRs)

Ver [`docs/adr/`](docs/adr/README.md): monólito modular, Flyway como fonte de verdade, JWT rotativo, WebSocket com Redis pub/sub, tradução com fallback, transações fora de chamadas HTTP e código sem Lombok.

---

## Próximos passos

- Guardar o áudio original (S3/MinIO) para o poder voltar a ouvir.
- Tradução em streaming enquanto a pessoa fala (sem premir botão).
- Conversas de grupo (o modelo de `Participant` já o permite).
- Migrar para Spring Boot 4 quando o Spring AI 2 estabilizar.
