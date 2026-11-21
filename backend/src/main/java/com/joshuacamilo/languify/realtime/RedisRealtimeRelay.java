package com.joshuacamilo.languify.realtime;

import com.fasterxml.jackson.databind.ObjectMapper;
import java.io.IOException;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.data.redis.connection.Message;
import org.springframework.data.redis.connection.MessageListener;
import org.springframework.messaging.simp.SimpMessagingTemplate;
import org.springframework.stereotype.Component;

/**
 * Recebe os eventos do canal Redis e entrega-os aos clientes WebSocket ligados a ESTA instância.
 *
 * <p>Par do {@link RealtimePublisher}. O {@link SimpMessagingTemplate} é a forma de "empurrar"
 * mensagens para o broker STOMP local.
 */
@Component
public class RedisRealtimeRelay implements MessageListener {

  private static final Logger log = LoggerFactory.getLogger(RedisRealtimeRelay.class);

  private final ObjectMapper objectMapper;
  private final SimpMessagingTemplate messagingTemplate;

  public RedisRealtimeRelay(ObjectMapper objectMapper, SimpMessagingTemplate messagingTemplate) {
    this.objectMapper = objectMapper;
    this.messagingTemplate = messagingTemplate;
  }

  @Override
  public void onMessage(Message message, byte[] pattern) {
    try {
      RealtimeEnvelope envelope = objectMapper.readValue(message.getBody(), RealtimeEnvelope.class);
      if (envelope.user() != null) {
        messagingTemplate.convertAndSendToUser(
            envelope.user(), envelope.destination(), envelope.payload());
      } else {
        messagingTemplate.convertAndSend(envelope.destination(), envelope.payload());
      }
    } catch (IOException e) {
      log.error("Evento de tempo real inválido recebido do Redis: {}", e.getMessage());
    }
  }
}
