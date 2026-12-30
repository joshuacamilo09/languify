# Languify 🌍

**English** · [Português](README.pt.md)

> Speak your language, hear theirs. Real-time text and voice translation for two people who don't share a language.

Personal project, **completed in December 2026**: a Spring Boot backend and a Flutter app, both running locally with Docker and an emulator.

![Languify API in Swagger UI](docs/images/swagger.png)

## Architecture

```mermaid
flowchart LR
    APP[Flutter app] -- "REST + JWT" --> API
    APP -- "WebSocket / STOMP + JWT" --> API
    API["Spring Boot API<br/>(modular monolith, stateless)"]
    API --> PG[("PostgreSQL + PostGIS")]
    API --> R[("Redis<br/>cache · presence · rate limits · pub/sub")]
    R -. "events between instances" .-> API
    API --> TR["Translation<br/>DeepL · LibreTranslate · LLM"]
    API --> STT["Speech-to-text<br/>Whisper-compatible API"]
```

**Backend:** Java 21 · Spring Boot 3.5 · Spring Security · PostgreSQL 16 + PostGIS · Redis · WebSocket/STOMP · Spring AI · Resilience4j · Flyway · Testcontainers · Docker · Prometheus/Grafana

**App:** Flutter · Riverpod · go_router · Dio · STOMP

Some decisions worth a look:

- **No open database transaction while waiting for an external API.** A message is read, translated and saved in separate steps ([ADR 0006](backend/docs/adr/0006-transacoes-fora-de-chamadas-http.md)).
- **Clients are only notified after the commit**, through domain events, so nobody receives a message that was never saved.
- **Refresh tokens rotate, and reusing an old one revokes every session** of that user ([ADR 0003](backend/docs/adr/0003-jwt-refresh-rotativo.md)).
- **Redis pub/sub relays real-time events between API instances** ([ADR 0004](backend/docs/adr/0004-websocket-redis-pubsub.md)).
- **Translation providers are interchangeable**, with retry, circuit breaker and fallback ([ADR 0005](backend/docs/adr/0005-traducao-strategy-fallback.md)).

The ADRs, code comments and detailed docs are in Portuguese.

## Features

- **Remote conversations:** two people, two phones, each in their own language, with presence, typing indicators and read receipts.
- **Face-to-face mode:** one phone, split screen, with translations read aloud.
- **Voice messages:** recording, validation, transcription and translation.
- **AI agent (optional):** context-aware translation, slang and culture explanations, reply suggestions and summaries.
- **History and map:** full-text search across conversations and a map of where they happened.
- **Accounts and privacy:** email/password login with refresh token rotation, data export and account deletion.

Authentication, messaging, access rules, search, map queries and account deletion are covered by integration tests with Testcontainers; translation fallback and caching by unit tests.

**Needs your own credentials:** DeepL (translation), a Whisper-compatible API (speech), an LLM provider (AI agent, off by default), and Google, Apple and Firebase (social sign-in and push notifications).

## Running it

You need Docker. No API keys are required: without them, translation and transcription use mock providers.

```bash
cd backend
cp .env.example .env
echo "JWT_SECRET=$(openssl rand -base64 48)" >> .env
docker compose up -d --build
```

Swagger UI: <http://localhost:8080/swagger-ui.html>

```bash
./mvnw verify             # unit and integration tests (needs JDK 21 and Docker)
./scripts/smoke-test.sh   # end-to-end checks against the running API (needs jq)
```

To run the app, follow the native setup in the [app README](frontend/README.md) and then use `flutter run`.

For real translations, set `DEEPL_API_KEY` in `.env`. All settings are listed in the [backend README](backend/README.md).

## Documentation (Portuguese)

- [Backend: architecture, API, security, tests](backend/README.md)
- [Architecture decision records](backend/docs/adr/README.md)
- [Flutter app](frontend/README.md)
- [Roadmap (initial plan, kept for reference)](docs/ROADMAP.md)

---

By Joshua Camilo. Languify began as a group project for the Mobile Development course at IADE and was then redesigned and rewritten from scratch as a solo project.

The code is public to read, but all rights are reserved. See [LICENCE](LICENCE).
