# Architecture Decision Records (ADR)

Cada ficheiro regista UMA decisão técnica importante: o contexto, o que se decidiu e as consequências.
Servem para explicar o "porquê" do código, a ti no futuro e a quem rever o projeto (ex.: numa entrevista).

| # | Decisão |
|---|---------|
| [0001](0001-monolito-modular.md) | Monólito modular organizado por funcionalidade |
| [0002](0002-flyway-fonte-de-verdade.md) | O Flyway é a única fonte de verdade do esquema |
| [0003](0003-jwt-refresh-rotativo.md) | JWT curto + refresh token rotativo com deteção de reutilização |
| [0004](0004-websocket-redis-pubsub.md) | WebSocket/STOMP escalado com Redis pub/sub |
| [0005](0005-traducao-strategy-fallback.md) | Fornecedores de tradução intercambiáveis com fallback |
| [0006](0006-transacoes-fora-de-chamadas-http.md) | Nenhuma transação aberta durante chamadas HTTP externas |
| [0007](0007-codigo-explicito-sem-lombok.md) | Código explícito, sem Lombok |
