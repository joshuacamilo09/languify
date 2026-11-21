# 0005 — Fornecedores de tradução intercambiáveis com fallback

**Estado:** aceite

## Contexto
Qualquer API externa vai, um dia, estar lenta ou em baixo. E os preços e a qualidade mudam: queremos poder trocar de fornecedor sem reescrever código.

## Decisão
- Interface `TranslationProvider` (padrão **Strategy**) com implementações `llm`, `deepl`, `libretranslate` e `mock`.
- A ordem vem da configuração (`TRANSLATION_PROVIDERS`). Fornecedores sem chave são saltados.
- Cada chamada passa por **Resilience4j**: retry (erros temporários) + **circuit breaker** por fornecedor (se falha muito, deixamos de o chamar durante 30 s).
- Se todos falharem, a mensagem é guardada com o texto original e `provider = "none"`: a conversa nunca pára.
- Cache em Redis (chave = SHA-256 de origem|destino|texto) para pedidos sem contexto.
- O fornecedor `llm` só trata pedidos **com contexto** (tradução que tem em conta a conversa). Os outros pedidos vão para o DeepL, mais barato e rápido.

## Consequências
- Acrescentar um fornecedor = 1 classe + 1 nome na configuração.
- Cada mensagem guarda `translation_provider` e `translation_latency_ms`, o que dá métricas reais por fornecedor (Grafana).
