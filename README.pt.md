# Languify 🌍

[English](README.md) · **Português**

> **Fala na tua língua. Ouve na deles.** Conversação e tradução por voz em tempo real, com um agente de IA que entende o contexto da conversa e um mapa das tuas conversas pelo mundo.

| | |
|---|---|
| **Backend** | Java 21 · Spring Boot 3.5 · PostgreSQL + PostGIS · Redis · WebSocket/STOMP · Spring AI · Resilience4j · Flyway · Testcontainers · Docker · Prometheus/Grafana |
| **App** | Flutter · Riverpod · go_router · Dio · STOMP · gravação de voz + TTS · flutter_map · design system próprio (Languify · Legenda, claro/escuro, acessível) |

## Estado

**Em desenvolvimento.** O backend está implementado e corre localmente com Docker, mas ainda não está em produção. A app Flutter está em curso: tem os ecrãs principais ligados à API, mas faltam o projeto iOS e as permissões de microfone e localização no Android. O login Google/Apple e as notificações push têm código, mas ainda não foram configurados com credenciais reais.

## O que faz

- **Conversa remota**: duas pessoas, dois telemóveis, cada uma na sua língua. As mensagens chegam traduzidas em tempo real.
- **Modo cara-a-cara**: um telemóvel na mesa, ecrã dividido. Cada pessoa fala e ouve a tradução em voz alta.
- **Voz**: premir, falar, largar → transcrição (Whisper) → tradução → voz.
- **Agente contextual**: tradução que tem em conta a conversa, explicação de calão e de notas culturais, sugestões de resposta e resumos.
- **Mapa e histórico**: onde e com quem falaste, com pesquisa em todas as conversas.
- **Privacidade**: Google/Apple Sign-In, exportação e eliminação de dados (RGPD).

## Estrutura

```
languify/
├── backend/                  API Spring Boot            → backend/README.md
├── frontend/                 App Flutter                → frontend/README.md
├── docs/ROADMAP.md           Milestones e sprints até às lojas
└── .github/workflows/        CI do backend e da app
```

## Arranque rápido

```bash
# 1. Backend
cd backend
cp .env.example .env
echo "JWT_SECRET=$(openssl rand -base64 48)" >> .env
docker compose up -d --build
open http://localhost:8080/swagger-ui.html

# 2. App (num emulador Android ou simulador iOS)
cd ../frontend
flutter create --org com.joshuacamilo --project-name languify_app --platforms android,ios .
rm -f test/widget_test.dart
flutter pub get
flutter run
```
Antes do `flutter run`, faz a configuração nativa (permissões) descrita em [`frontend/README.md`](frontend/README.md#configuração-nativa-obrigatória).

Sem chaves de API, tudo funciona em modo de desenvolvimento: tradução e voz "mock". Para traduções reais chega uma chave grátis do DeepL (`DEEPL_API_KEY`). Para o agente, grátis, usa o Ollama local (ver `backend/README.md`).

## Documentação

- [Backend: arquitetura, API, segurança, escalabilidade, testes, deploy](backend/README.md)
- [Decisões técnicas (ADRs)](backend/docs/adr/README.md)
- [App: ecrãs, configuração nativa, estrutura](frontend/README.md)
- [Roadmap (plano inicial)](docs/ROADMAP.md)

---

Projeto de Joshua Camilo. Começou como projeto de grupo da cadeira de Desenvolvimento Móvel (IADE) e foi redesenhado e reescrito de raiz.
