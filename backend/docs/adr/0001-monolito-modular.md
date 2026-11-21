# 0001 — Monólito modular organizado por funcionalidade

**Estado:** aceite

## Contexto
O projeto antigo organizava os pacotes por camada técnica *dentro* de cada pasta (`Chat/Controller`, `Chat/Service`...) com nomes inconsistentes. Microserviços seriam exagero para uma pessoa e um produto nesta fase.

## Decisão
Um único deployable (Spring Boot), dividido em **módulos por funcionalidade**: `auth`, `user`, `conversation`, `translation`, `speech`, `realtime`, `agent`, `location`, `notification`, `language` e `common`. Os módulos comunicam por serviços públicos e por **eventos de domínio** (`MessageCreatedEvent`, ...), não por acesso direto às tabelas uns dos outros.

## Consequências
- Tudo o que diz respeito a uma funcionalidade está numa pasta → fácil de encontrar e explicar.
- Os eventos desacoplam efeitos secundários (WebSocket, push) do fluxo principal.
- Se um dia um módulo precisar de escalar à parte (ex.: `speech`), já tem fronteiras claras para ser extraído.
