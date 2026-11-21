package com.joshuacamilo.languify.realtime;

import com.fasterxml.jackson.databind.JsonNode;

/**
 * O que viaja no canal Redis entre instâncias da API.
 *
 * @param destination destino STOMP (ex.: /topic/conversations/123 ou /queue/events)
 * @param user se não for null, o evento é só para este utilizador (fila pessoal)
 * @param payload o {@link RealtimeEvent} já em JSON
 */
public record RealtimeEnvelope(String destination, String user, JsonNode payload) {}
