# 0004 — WebSocket/STOMP escalado com Redis pub/sub

**Estado:** aceite

## Contexto
O broker STOMP "simples" do Spring vive em memória. Com 2+ instâncias atrás de um load balancer, dois utilizadores da mesma conversa podem estar ligados a instâncias diferentes e não se ouvirem.

## Opções
1. Broker externo (RabbitMQ/ActiveMQ com STOMP relay): robusto, mas é mais uma peça de infraestrutura para manter.
2. **Redis pub/sub como ponte entre instâncias**: já usamos Redis para cache, presença e rate limit.

## Decisão
Opção 2. Os serviços nunca enviam diretamente para o broker: publicam um `RealtimeEnvelope` no canal Redis `languify:realtime` (`RealtimePublisher`). Todas as instâncias estão subscritas (`RedisRealtimeRelay`) e entregam aos clientes que têm ligados.

## Consequências
- Escala horizontalmente sem infraestrutura extra.
- Pub/sub do Redis é "fire and forget": se uma instância estiver em baixo no momento, perde o evento. Aceitável, porque a mensagem está sempre na BD e a app volta a carregá-la ao reconectar.
- Se for preciso garantia de entrega, troca-se por Redis Streams ou RabbitMQ sem mexer nos serviços (só no publisher/relay).
