# Languify — Roadmap até às lojas

> Conversação e tradução por voz em tempo real, com histórico no mapa e um agente que entende o contexto.
> Projeto a solo do Joshua Camilo. Backend em Java/Spring Boot, app em Flutter (Dart), publicação na App Store e no Google Play.

**Ritmo assumido:** ~2h/dia de programação (≈14h/semana). Sprints de 2 semanas (os de setup e design têm 1).
**Início:** segunda, 26 out 2026 · **Lançamento previsto:** início de junho de 2027.
As datas são uma referência, não um contrato. Ajusta-as às épocas de exames e empurra o calendário em vez de cortar qualidade.

---

## Índice

1. [Visão do produto](#1-visão-do-produto)
2. [Decisões técnicas](#2-decisões-técnicas)
3. [Milestones](#3-milestones)
4. [Calendário dos sprints](#4-calendário-dos-sprints)
5. [Fase A — Backend](#fase-a--backend)
6. [Fase B — Design](#fase-b--design)
7. [Fase C — App Flutter](#fase-c--app-flutter)
8. [Fase D — Lançamento](#fase-d--lançamento)
9. [Custos](#9-custos)
10. [Como trabalhamos](#10-como-trabalhamos)
11. [O que vai para o CV](#11-o-que-vai-para-o-cv)

---

## 1. Visão do produto

| Funcionalidade | O que faz |
|---|---|
| **Conversa remota em tempo real** | Duas pessoas, cada uma no seu telemóvel e na sua língua. Cada mensagem chega já traduzida, por texto e por voz. |
| **Modo cara-a-cara** | Um só telemóvel, ecrã dividido e virado para as duas pessoas. Cada uma fala na sua língua e a app traduz para a outra. |
| **Voz** | Fala → texto (STT) → tradução → voz (TTS), com escolha de voz nas definições. |
| **Agente contextual** | A tradução tem em conta o resto da conversa. Explica calão e diferenças culturais, sugere respostas e resume conversas. |
| **Mapa e histórico** | Cada conversa fica com data, línguas e localização. Dá para ver tudo num mapa e pesquisar no histórico. |
| **Conta e privacidade** | Email/password, Google e Apple. Exportar dados e apagar a conta (RGPD + regras da App Store). |

**Fora de âmbito na v1:** chamadas de voz contínuas tipo telefonema, grupos com mais de 2 pessoas e modo offline completo. Ficam no [backlog pós-lançamento](#backlog-pós-lançamento).

---

## 2. Decisões técnicas

### Backend

| Área | Escolha | Porquê |
|---|---|---|
| Linguagem | **Java 21** (LTS) | Records, pattern matching, virtual threads (úteis para chamadas a APIs externas). |
| Framework | **Spring Boot 3.5.x** | Já é o que o projeto usa. |
| Base de dados | **PostgreSQL 16 + PostGIS** | Relacional + consultas geográficas para o mapa. Sai o driver de MySQL. |
| Migrações | **Flyway** | Acaba o `ddl-auto=update`; o esquema passa a estar versionado. |
| Cache / presença / rate limit | **Redis** | Cache de traduções, quem está online, limites por utilizador, pub/sub do WebSocket. |
| Tempo real | **WebSocket + STOMP** (Spring Messaging) | O Flutter tem cliente STOMP (`stomp_dart_client`). Autenticação com JWT no `CONNECT`. |
| Tradução | **Interface `TranslationProvider`** com várias implementações (DeepL / LibreTranslate / LLM) | Padrão Strategy: troca-se o fornecedor por configuração, com fallback automático. |
| Resiliência | **Resilience4j** | Circuit breaker, retry e timeout nas APIs externas. |
| IA | **Spring AI** | Abstração sobre o modelo de linguagem para o agente contextual. |
| STT | **Whisper** (API ou self-hosted), atrás de uma interface `SpeechToTextProvider` | Pipeline de áudio no servidor: é a parte mais "backend" do projeto. |
| TTS | **No dispositivo** (`flutter_tts`) na v1 | Grátis e sem latência de rede. O servidor pode passar a gerar a voz mais tarde. |
| Push | **Firebase Cloud Messaging** (Android + iOS via APNs) | Convites para conversa e mensagens com a app fechada. |
| Documentação da API | **springdoc-openapi** | Swagger UI + geração automática do cliente Dart. |
| Testes | **JUnit 5, Mockito, Testcontainers, JaCoCo** | Testes de integração contra Postgres e Redis reais. Meta: ≥ 70% de cobertura. |
| Observabilidade | **Actuator + Micrometer + Prometheus + Grafana**, logs em JSON | Métricas reais para mostrar (latência da tradução, mensagens por segundo). |
| CI/CD | **GitHub Actions** → imagem Docker no GHCR → deploy | Build, testes e análise em cada PR. |
| Deploy | VPS (ex.: Hetzner) com Docker Compose, **ou** Fly.io | Decide-se no Sprint 8, comparando preço e suporte a WebSocket. |

### Estrutura de pacotes (por funcionalidade, nomes em inglês)

```
com.joshuacamilo.languify
├── auth/            # registo, login, JWT, refresh tokens, Google, Apple
├── user/            # perfil, definições, exportação/eliminação de dados
├── conversation/    # conversas, mensagens, modo cara-a-cara
├── realtime/        # config STOMP, handlers, presença
├── translation/     # TranslationProvider + implementações + cache
├── speech/          # SpeechToTextProvider + pipeline de áudio
├── agent/           # agente contextual (Spring AI)
├── location/        # PostGIS, geocodificação, endpoints do mapa
├── notification/    # FCM
└── common/          # erros (ProblemDetail), segurança, config, utilitários
```

### Modelo de dados (rascunho)

```
users            (id, name, email, password_hash NULL, auth_provider, native_language, role, created_at)
refresh_tokens   (id, user_id, token_hash, expires_at, revoked_at)
user_settings    (user_id, voice_type, theme_mode, auto_play_tts, location_consent)
conversations    (id, type[REMOTE|FACE_TO_FACE], created_by, status, created_at, ended_at, location GEOGRAPHY(Point), city, country)
participants     (conversation_id, user_id NULL, language, display_name)
messages         (id, conversation_id, sender_participant_id, original_text, original_language,
                  translated_text, target_language, audio_url NULL, provider, latency_ms, created_at)
agent_insights   (id, message_id, type[EXPLANATION|SUGGESTION|SUMMARY], content, created_at)
```

### App (Fase C)

| Área | Escolha |
|---|---|
| Framework | **Flutter** (Dart): um só código para iOS e Android |
| Estado | **Riverpod** |
| Navegação | **go_router** |
| HTTP | **dio** + cliente gerado a partir do OpenAPI (`openapi-generator`, `dart-dio`) |
| Modelos | **freezed** + **json_serializable** |
| Tempo real | **stomp_dart_client** |
| Áudio | **record** (gravar), **flutter_tts** (falar) |
| Mapa | **flutter_map** (OpenStreetMap, grátis) |
| Tokens | **flutter_secure_storage** |
| Login social | **google_sign_in**, **sign_in_with_apple** |
| Push | **firebase_messaging** |
| Testes | testes unitários, testes de widgets e `integration_test` |

> **iOS precisa de macOS + Xcode** para compilar e assinar. Ficando com o MacBook para programar, está resolvido. Se um dia não houver Mac, a alternativa é CI com runners macOS (Codemagic ou GitHub Actions).
> Para testar em iPhone real, basta o simulador do Xcode até à beta; na beta, o TestFlight serve para amigos com iPhone.

---

## 3. Milestones

| # | Milestone | Quando | Prova de que está feito |
|---|---|---|---|
| **M0** | Repo público e base limpa | fim S0 · 1 nov | Repo no GitHub, `docker compose up` arranca tudo, CI verde. |
| **M1** | Backend seguro | fim S2 · 29 nov | Problemas de segurança fechados, auth completa, testes de integração a correr. |
| **M2** | **Conversa traduzida em tempo real** | fim S4 · 27 dez | Dois clientes de teste falam por WebSocket e recebem traduções. **Primeira demo mostrável no CV.** |
| **M3** | Voz + agente | fim S6 · 24 jan | Áudio entra, tradução sai; o agente explica e sugere. |
| **M4** | **Backend v1.0 em produção** | fim S8 · 21 fev | API pública com HTTPS, Swagger, métricas, README com arquitetura, tag `v1.0.0`. |
| **M5** | Design aprovado | fim S9 · 28 fev | Todos os ecrãs desenhados no Claude Design + design system. |
| **M6** | App a correr no telemóvel | fim S11 · 28 mar | Login + conversa em tempo real a funcionar num dispositivo real. |
| **M7** | App completa | fim S14 · 9 mai | Todas as funcionalidades da v1, testes, acessibilidade, PT/EN/ES na interface. |
| **M8** | Beta pública | fim S15 · 23 mai | TestFlight + teste fechado no Play (12 testers durante 14 dias). |
| **M9** | **Nas lojas** 🚀 | fim S16 · 6 jun | Aprovada e publicada na App Store e no Google Play. |

---

## 4. Calendário dos sprints

| Sprint | Datas | Fase | Foco |
|---|---|---|---|
| S0 | 26 out – 1 nov | A | Setup e repo novo |
| S1 | 2 – 15 nov | A | Correções de segurança + refactor de domínio |
| S2 | 16 – 29 nov | A | Auth completa + erros + base de testes |
| S3 | 30 nov – 13 dez | A | Conversas v1 + tempo real (WebSocket) |
| S4 | 14 – 27 dez | A | Motor de tradução |
| S5 | 28 dez – 10 jan | A | Voz (STT) + modo cara-a-cara |
| S6 | 11 – 24 jan | A | Agente contextual |
| S7 | 25 jan – 7 fev | A | Mapa, histórico, pesquisa, RGPD |
| S8 | 8 – 21 fev | A | Produção: observabilidade, carga, deploy, docs |
| S9 | 22 – 28 fev | B | Design no Claude Design |
| S10 | 1 – 14 mar | C | Flutter: base + autenticação |
| S11 | 15 – 28 mar | C | Conversas + chat em tempo real |
| S12 | 29 mar – 11 abr | C | Voz + modo cara-a-cara |
| S13 | 12 – 25 abr | C | Agente + mapa + histórico |
| S14 | 26 abr – 9 mai | C | Definições, push, polimento, testes |
| S15 | 10 – 23 mai | D | Beta (TestFlight + teste fechado no Play) |
| S16 | 24 mai – 6 jun | D | Submissão, revisão e lançamento |

---

## Fase A — Backend

### S0 · Setup e repo novo (1 semana)

**Objetivo:** começar limpo, num repo teu, com tudo a arrancar com um comando.

- [ ] Criar o repo `languify-backend` no GitHub (público), com `.gitignore` (sem `target/`, `.idea/`, `__MACOSX/`)
- [ ] Importar o código antigo num primeiro commit `chore: import legacy code` (fica registado o que herdaste e o que construíste)
- [ ] Mudar o pacote para `com.joshuacamilo.languify` e reorganizar por funcionalidade (estrutura da secção 2)
- [ ] Subir para Java 21; tirar `mysql-connector-j`; acrescentar Flyway, springdoc, Testcontainers e Resilience4j
- [ ] `docker-compose.yml` com Postgres+PostGIS, Redis e a app
- [ ] Perfis `dev`, `test` e `prod`; segredos **só** em variáveis de ambiente; `application-example.yml` documentado
- [ ] Configurar Spotless (google-java-format) + Checkstyle
- [ ] GitHub Actions: build + testes em cada push e PR
- [ ] README inicial: o que é, como correr localmente

**Pronto quando:** `git clone && docker compose up` arranca a API, o CI está verde e o JWT secret antigo já não existe no código.

---

### S1 · Correções de segurança + refactor de domínio

**Objetivo:** fechar os buracos e pôr o modelo de dados como deve ser.

**Segurança**
- [ ] JWT secret lido do ambiente (gerar um novo; o antigo considera-se comprometido)
- [ ] Acabar com os endpoints `/{id}` controlados pelo cliente: passa a ser `/api/v1/users/me`, com o utilizador tirado do token
- [ ] Verificar dono/participante em todas as operações de conversa (deixar de receber `userId` como parâmetro)
- [ ] Trocar o `@JsonIgnore` do `net.minidev` pelo do Jackson e nunca devolver entidades JPA (só DTOs/records)
- [ ] `password` nullable + campo `auth_provider`, para quem entra com Google/Apple não rebentar o login
- [ ] Endpoint de admin isolado em `/api/v1/admin/**`

**Domínio**
- [ ] Renomear campos para inglês camelCase (`nome` → `name`, `native_idiom` → `nativeLanguage`, `origin_Idiom` → …)
- [ ] Línguas como códigos BCP-47 (`pt-PT`, `en-US`) em vez de texto livre
- [ ] Migrações Flyway `V1__init.sql` com o novo modelo (secção 2)
- [ ] `Chat` → `Conversation` + `Participant` (prepara o modo cara-a-cara e grupos no futuro)
- [ ] Evitar conversas duplicadas entre os mesmos dois utilizadores
- [ ] DTOs como `record`s Java; mapeamento com MapStruct

**Pronto quando:** um utilizador não consegue ler, alterar ou apagar nada de outro, e há testes que provam isso.

---

### S2 · Auth completa + erros + base de testes

**Objetivo:** autenticação de nível de produção e uma API previsível.

- [ ] Access token curto (15 min) + **refresh token com rotação** (guardado em hash, revogável)
- [ ] `POST /auth/refresh`, `POST /auth/logout` (revoga o refresh)
- [ ] **Sign in with Apple** (validar o identity token com as chaves públicas da Apple). Obrigatório na App Store por haver login com Google (diretriz 4.8).
- [ ] Atualizar o Google Sign-In (a `JacksonFactory` está obsoleta → `GsonFactory`) e associar a conta se o email já existir
- [ ] Validação de inputs com `@Valid` + regras de password
- [ ] `@RestControllerAdvice` global com respostas **ProblemDetail (RFC 9457)**; acabar com `RuntimeException` genéricas
- [ ] Exceções de domínio: `NotFoundException`, `ForbiddenException`, `ConflictException`
- [ ] API versionada em `/api/v1`, nomes REST (`POST /conversations` em vez de `/createChat`)
- [ ] Testcontainers configurado: testes de integração de auth e de autorização
- [ ] JaCoCo no CI

**Pronto quando:** registo → login → refresh → logout funcionam com os 3 métodos, e todos os erros têm o mesmo formato JSON.

---

### S3 · Conversas v1 + tempo real

**Objetivo:** duas pessoas a trocar mensagens ao vivo.

**REST**
- [ ] `POST /conversations` (convidar um utilizador), `GET /conversations` (paginado), `GET /conversations/{id}`, `DELETE`/arquivar
- [ ] `GET /conversations/{id}/messages` com paginação por cursor
- [ ] Pesquisa de utilizadores para iniciar conversa

**WebSocket**
- [ ] Endpoint STOMP `/ws` com JWT validado no frame `CONNECT` (`ChannelInterceptor`)
- [ ] `SEND /app/conversations/{id}/messages` → guardar → `SUBSCRIBE /topic/conversations/{id}`
- [ ] Autorização por subscrição: só os participantes ouvem o tópico
- [ ] Presença (online/offline, "a escrever") em Redis com TTL
- [ ] Indicação de entregue/lida
- [ ] Teste de integração com dois clientes STOMP

**Pronto quando:** dois clientes de teste (script ou Postman) conversam em tempo real e as mensagens ficam guardadas.

---

### S4 · Motor de tradução

**Objetivo:** cada mensagem sai traduzida, de forma rápida, barata e à prova de falhas.

- [ ] Interface `TranslationProvider` + implementações: **DeepL** (principal), **LibreTranslate** (fallback/grátis), **LLM** (para usar com contexto no S6)
- [ ] Fornecedor escolhido por configuração; fallback automático quando um falha
- [ ] Resilience4j: timeout, retry com backoff e circuit breaker por fornecedor
- [ ] Cache em Redis (chave = hash de texto + par de línguas)
- [ ] Deteção automática da língua de origem
- [ ] Ligar ao fluxo do WebSocket: mensagem → tradução → broadcast com original + tradução
- [ ] Guardar `provider` e `latency_ms` em cada mensagem (dados para métricas)
- [ ] Testes com WireMock a simular os fornecedores (incluindo falhas)

**Pronto quando:** M2 ✅ — conversa PT ↔ EN em tempo real, e se o DeepL for abaixo continua a funcionar.

---

### S5 · Voz (STT) + modo cara-a-cara

**Objetivo:** falar em vez de escrever, e usar a app com um só telemóvel.

**Voz**
- [ ] Interface `SpeechToTextProvider` + implementação Whisper
- [ ] `POST /conversations/{id}/audio` (multipart, limite de tamanho/duração) → STT → tradução → broadcast
- [ ] Processamento assíncrono (virtual threads ou `@Async`) com estado `PROCESSING → DONE/FAILED` enviado pelo WebSocket
- [ ] Guardar o áudio opcionalmente (S3/MinIO ou disco), com limpeza automática
- [ ] Validar formato (m4a/aac/wav) e rejeitar ficheiros maliciosos ou enormes
- [ ] Definições: tipo de voz, reprodução automática da tradução

**Modo cara-a-cara**
- [ ] `type = FACE_TO_FACE`: um utilizador, dois participantes (o segundo sem conta, só língua + nome)
- [ ] Endpoint para alternar quem está a falar
- [ ] Tradução sempre para a língua do outro participante

**Pronto quando:** um ficheiro de áudio em português chega ao outro lado como texto em inglês, nos dois modos.

---

### S6 · Agente contextual

**Objetivo:** o diferencial do produto, tradução que entende a conversa.

- [ ] Spring AI configurado, com o modelo atrás de uma interface
- [ ] **Tradução com contexto:** usar as últimas N mensagens para resolver ambiguidades, tom e pronomes
- [ ] **"Explica-me isto":** `POST /messages/{id}/explain` → calão, expressões e notas culturais
- [ ] **Sugestões de resposta:** 3 sugestões curtas na língua do utilizador, com a tradução
- [ ] **Resumo da conversa** ao terminar, guardado em `agent_insights`
- [ ] Prompts versionados em ficheiros (não espalhados no código), com testes de regressão
- [ ] Limite de pedidos por utilizador (Bucket4j + Redis) e orçamento diário de tokens
- [ ] Proteção contra prompt injection (o texto do utilizador é sempre tratado como dados)

**Pronto quando:** M3 ✅ — o agente explica uma gíria real e sugere respostas plausíveis, sem passar o limite de custo.

---

### S7 · Mapa, histórico, pesquisa, RGPD

**Objetivo:** a parte "traduzir experiências": onde e quando falaste com quem.

- [ ] Localização vinda do **GPS do cliente** (com consentimento), com fallback por IP; guardada como `GEOGRAPHY(Point)`
- [ ] Geocodificação inversa (cidade/país) com cache
- [ ] `GET /map/conversations?bbox=...` → pontos agrupados por zoom (`ST_ClusterDBSCAN` ou agrupamento por grelha)
- [ ] Estatísticas: países, línguas usadas, nº de conversas
- [ ] **Pesquisa no histórico** com full-text search do Postgres (`tsvector`, multilíngue), em vez do `LIKE '%...%'`
- [ ] **RGPD:** `GET /users/me/export` (JSON com todos os dados) e `DELETE /users/me` (apaga a conta e os dados associados, exigido pela App Store, 5.1.1(v))
- [ ] Desativar a localização apaga as coordenadas guardadas

**Pronto quando:** o mapa devolve conversas agrupadas, a pesquisa encontra mensagens por palavra e apagar a conta apaga tudo.

---

### S8 · Produção

**Objetivo:** M4 ✅ — backend v1.0 online e apresentável.

- [ ] Actuator + Micrometer: métricas próprias (latência da tradução por fornecedor, mensagens/s, ligações WebSocket ativas)
- [ ] Prometheus + Grafana no Compose, com um dashboard exportado para o repo
- [ ] Logs JSON com correlation ID por pedido
- [ ] Rate limiting global por IP/utilizador
- [ ] Teste de carga com **k6** ou **Gatling** (ex.: 200 ligações WebSocket simultâneas), com resultados no README
- [ ] Redis pub/sub como broker do STOMP, para correr **2 instâncias** atrás de um load balancer
- [ ] Escolher o deploy (VPS vs Fly.io) → HTTPS, domínio, backups automáticos do Postgres
- [ ] Pipeline de CD: merge na `main` → imagem no GHCR → deploy
- [ ] README final: diagrama de arquitetura, decisões (ADRs em `docs/adr/`), como correr, link para o Swagger
- [ ] Tag `v1.0.0` + release notes

**Pronto quando:** a API está pública com HTTPS, o Swagger está acessível e o README explica tudo a um recrutador em 2 minutos.

---

## Fase B — Design

### S9 · Design no Claude Design (1 semana)

**Objetivo:** M5 ✅ — saber exatamente o que vais construir antes de escrever Dart.

- [x] Design system: cores, tipografia, espaçamentos, componentes, modo claro/escuro
- [x] Ecrãs:
  - [x] Onboarding (3 passos) + escolha da língua nativa
  - [x] Login / registo (email, Google, Apple)
  - [x] Lista de conversas + pesquisa de utilizadores
  - [x] Conversa remota (bolhas com original/tradução, botão de microfone, estados de gravação)
  - [x] Modo cara-a-cara (ecrã dividido, metade de cima rodada 180°)
  - [x] Painel do agente (explicação, sugestões, resumo)
  - [x] Mapa + detalhe de uma conversa
  - [x] Histórico + pesquisa
  - [x] Perfil, definições, privacidade (exportar/apagar conta)
  - [x] Estados vazios, de carregamento, de erro e sem rede
- [ ] Ícone da app (ainda por fazer) + ecrã de arranque
- [x] Rever a lista de ecrãs contra o OpenAPI: todos os dados que cada ecrã precisa existem na API (acrescentados: `messageCount`, filtros `type`/`q`, `/map/conversations`, `bounds` nos clusters, explicação e resumo estruturados, mudar língua no cara-a-cara)

**Pronto quando:** todos os ecrãs estão aprovados e nenhum precisa de um endpoint que ainda não existe.

---

## Fase C — App Flutter

### S10 · Base + autenticação

- [ ] Projeto Flutter (`languify_app`), flavors `dev`/`prod`, ícone e ecrã de arranque
- [ ] Arquitetura por funcionalidade (`features/auth`, `features/conversation`, …) com camadas data/domain/presentation
- [ ] Riverpod, go_router, dio com interceptor de refresh automático do token
- [ ] Cliente da API gerado a partir do OpenAPI do backend
- [x] Tema a partir do design system (claro/escuro)
- [ ] Ecrãs de onboarding, login e registo (email, Google, Apple)
- [ ] Tokens no `flutter_secure_storage`
- [ ] CI: `flutter analyze` + testes em cada PR

### S11 · Conversas + chat em tempo real

- [ ] Lista de conversas (paginação, pull-to-refresh)
- [ ] Iniciar conversa (pesquisar utilizador)
- [ ] Ecrã de chat com ligação STOMP, reconexão automática, presença e "a escrever"
- [ ] Bolhas com original + tradução (toque para alternar)
- [ ] Envio otimista + estados de entregue/lida
- [ ] Cache local das últimas mensagens (Drift ou Isar) para abrir instantâneo

**→ M6 ✅** no fim deste sprint, testado num Android real.

### S12 · Voz + modo cara-a-cara

- [ ] Botão de microfone (premir e falar) com `record`, waveform e limite de duração
- [ ] Upload do áudio + estados de processamento
- [ ] Ler a tradução em voz alta com `flutter_tts` (respeita a voz escolhida)
- [ ] Permissões de microfone bem explicadas (textos no `Info.plist` e no `AndroidManifest`)
- [ ] Modo cara-a-cara: ecrã dividido, metade rodada, troca de falante com um toque

### S13 · Agente + mapa + histórico

- [ ] Toque longo numa mensagem → "Explicar" (bottom sheet)
- [ ] Chips de sugestões de resposta por cima do teclado
- [ ] Resumo no fim da conversa
- [ ] Mapa com `flutter_map`, clusters e detalhe da conversa
- [ ] Pedido de permissão de localização com explicação (e funcionar sem ela)
- [ ] Histórico com pesquisa

### S14 · Definições, push, polimento, testes

- [ ] Perfil, definições (voz, tema, reprodução automática, localização)
- [ ] Privacidade: exportar dados, **apagar conta dentro da app**
- [ ] Notificações push com FCM (convites e mensagens), com deep link para a conversa
- [ ] Interface traduzida (PT, EN, ES) com `flutter_localizations`/ARB
- [ ] Acessibilidade: tamanhos de texto dinâmicos, labels para leitor de ecrã, contraste
- [ ] Estados de erro, sem rede e vazios, todos tratados
- [ ] Testes unitários (providers/repos), testes de widgets dos ecrãs principais, 1 teste de integração ponta a ponta
- [ ] Recolha de crashes (Firebase Crashlytics ou Sentry)
- [ ] **Começar já a recrutar os 12 testers do Play** (amigos, colegas do IADE)

**→ M7 ✅** app completa.

---

## Fase D — Lançamento

### S15 · Beta

**Contas e requisitos**
- [ ] Inscrição no **Apple Developer Program** (individual), que pode demorar alguns dias a aprovar, por isso faz isto cedo, idealmente no S14
- [ ] Conta de **Google Play Console** (pessoal)
- [ ] **Política de privacidade** e **termos** publicados num URL (página simples, ex.: GitHub Pages)
- [ ] Página de suporte / email de contacto

**iOS**
- [ ] Bundle ID, certificados e perfis de provisionamento (ou deixar o Xcode gerir automaticamente)
- [ ] Capability "Sign in with Apple" + push (APNs key no Firebase)
- [ ] Build de release → **TestFlight** → testers externos

**Android**
- [ ] Keystore de upload (guardado com backup seguro!) + Play App Signing
- [ ] App Bundle (`.aab`) → **teste fechado** com **≥ 12 testers durante 14 dias seguidos** (obrigatório para contas pessoais novas antes de poder publicar)

**Durante a beta**
- [ ] Recolher feedback (formulário simples), corrigir bugs críticos
- [ ] Monitorizar crashes e métricas do backend com utilizadores reais

**→ M8 ✅**

### S16 · Submissão e lançamento

**App Store Connect**
- [ ] Ficha da app: nome, subtítulo, descrição, palavras-chave (PT + EN)
- [ ] Screenshots para os tamanhos de iPhone exigidos
- [ ] **Etiquetas de privacidade** (que dados recolhes: email, localização, áudio, conteúdo das mensagens)
- [ ] Conta de demonstração para o revisor da Apple + notas de revisão a explicar o modo cara-a-cara e o uso do microfone
- [ ] Classificação etária
- [ ] Submeter → responder a eventuais rejeições → publicar

**Google Play**
- [ ] Ficha da loja, screenshots, gráfico de destaque
- [ ] Formulário de **Segurança dos dados**
- [ ] Questionário de classificação de conteúdo
- [ ] Pedir acesso à produção (depois dos 14 dias de teste) → publicar

**Checklist anti-rejeição (Apple)**
- [ ] Sign in with Apple disponível ao lado do Google (4.8)
- [ ] Apagar conta dentro da app (5.1.1(v))
- [ ] Todas as permissões com texto claro do porquê
- [ ] Nada de ecrãs "em construção" ou links partidos
- [ ] A app funciona com o backend de produção durante a revisão

**→ M9 ✅ 🚀** Languify nas lojas.

---

## Backlog pós-lançamento

- Modo conversa contínua (tradução em streaming enquanto se fala, sem premir botão)
- Conversas de grupo (3+ pessoas, cada uma na sua língua)
- TTS no servidor com vozes mais naturais
- Tradução offline de frases essenciais
- Versão web (React), para praticar o fullstack
- Widget / atalho para abrir o modo cara-a-cara rapidamente

---

## 9. Custos

Valores indicativos: confirma os preços atuais antes de te inscreveres.

| Item | Tipo | Notas |
|---|---|---|
| Apple Developer Program | anual (~99 €/ano) | Obrigatório para TestFlight e App Store. |
| Google Play Console | pagamento único (~25 USD) | |
| Servidor (VPS ou Fly.io) | mensal, baixo | Decide-se no S8. |
| Domínio | anual | Opcional, mas fica melhor no CV. |
| DeepL / Whisper / LLM | por uso | Começa nos planos grátis/créditos; o limite por utilizador do S6 controla a fatura. |

**Até ao S14 o custo pode ser praticamente zero:** tudo corre localmente em Docker, e as APIs têm planos grátis ou podem ser simuladas.

---

## 10. Como trabalhamos

**Cada sprint**
1. **Planeamento (início):** abrimos este ficheiro, criamos as issues do sprint no GitHub (uma por checkbox) e pomo-las num GitHub Project (quadro To do / Doing / Done).
2. **Execução:** uma branch por issue (`feat/s3-stomp-auth`), commits no formato Conventional Commits (`feat:`, `fix:`, `refactor:`, `test:`), PR com descrição, CI verde antes do merge.
3. **Fecho:** marcar as checkboxes aqui, uma demo curta para ti próprio (gravar o ecrã dá jeito para o portfólio) e anotar o que correu mal.

**Regras**
- Nada entra na `main` sem testes para a lógica nova.
- Nenhum segredo no repo, nunca.
- Quando houver uma decisão técnica importante, escreve-se um ADR curto em `docs/adr/`. É ótimo material para entrevistas.
- Se um sprint derrapar, empurra-se o calendário em vez de cortar testes.

---

## 11. O que vai para o CV

Quando o M4 estiver feito, já dá para pôr algo assim (ajusta aos números reais):

> **Languify** — App de tradução por voz em tempo real · Java 21, Spring Boot, PostgreSQL/PostGIS, Redis, WebSocket/STOMP, Flutter
> - Backend com mensagens em tempo real por WebSocket/STOMP, escalado horizontalmente com Redis pub/sub; testado com X ligações simultâneas.
> - Pipeline de voz → texto → tradução com fornecedores intercambiáveis (padrão Strategy), circuit breakers e cache, com latência p95 de X ms.
> - Agente contextual com Spring AI: tradução consciente do contexto, explicações culturais e sugestões de resposta, com rate limiting e controlo de custos.
> - Autenticação JWT com refresh tokens rotativos, Google e Apple Sign-In; conformidade RGPD (exportação e eliminação de dados).
> - CI/CD com GitHub Actions, testes de integração com Testcontainers (X% de cobertura), observabilidade com Prometheus/Grafana.
> - App Flutter publicada na App Store e no Google Play.

O link do repo + Swagger + vídeo de demo valem mais do que qualquer bullet.
