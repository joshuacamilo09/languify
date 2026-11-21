package com.joshuacamilo.languify.common.web;

import java.util.List;

/**
 * Página baseada em cursor (usada nas mensagens).
 *
 * <p>Porquê cursor e não "página 3"? Numa conversa chegam mensagens novas a toda a hora. Com
 * paginação por número, a página 2 "anda" quando chega uma mensagem e aparecem duplicados. Com
 * cursor pedimos "as 30 mensagens antes de X", que é estável.
 *
 * @param items itens desta página
 * @param nextCursor valor a enviar no próximo pedido ({@code ?before=...}); null se acabou
 */
public record CursorPage<T>(List<T> items, String nextCursor) {}
