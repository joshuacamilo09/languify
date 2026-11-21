# 0006 — Nenhuma transação aberta durante chamadas HTTP externas

**Estado:** aceite

## Contexto
Um `@Transactional` no método inteiro de "enviar mensagem" manteria uma ligação à BD ocupada durante a tradução (300 ms), o STT (1–3 s) ou o LLM (até vários segundos). Com um pool de 10 ligações, 10 mensagens de voz em simultâneo bloqueariam a API inteira.

## Decisão
Nos fluxos com chamadas externas (`MessageService`, `ConversationService`, `AgentService`) usamos `TransactionTemplate` explicitamente, em 3 fases:
1. **Leitura** (transação read-only curta): validar acesso e recolher o que é preciso.
2. **Chamada externa**, sem transação.
3. **Escrita** (transação curta): guardar e publicar o evento.

## Consequências
- O pool de ligações à BD deixa de ser o gargalo.
- Entre a fase 1 e a 3 o estado pode mudar (ex.: a conversa terminou). É um risco aceitável aqui; onde importasse, revalidava-se na fase 3.
- Combinado com virtual threads (Java 21), a API aguenta muitos pedidos em espera sem esgotar threads.
