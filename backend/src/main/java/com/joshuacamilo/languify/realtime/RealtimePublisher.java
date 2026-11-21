package com.joshuacamilo.languify.realtime;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.util.UUID;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.dao.DataAccessException;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Component;

/**
 * Publica eventos de tempo real para TODAS as instâncias da API.
 *
 * <p>O problema: com 2 instâncias atrás de um load balancer, o João pode estar ligado à instância
 * A e a Maria à B. Se a mensagem do João fosse entregue só pelo broker em memória da A, a Maria
 * nunca a recebia.
 *
 * <p>A solução: em vez de enviar diretamente, publicamos no canal Redis {@value #CHANNEL}. Todas
 * as instâncias estão subscritas ({@link RedisRealtimeRelay}) e cada uma entrega aos clientes que
 * tem ligados. Escala horizontalmente sem mudar mais nada.
 */
@Component
public class RealtimePublisher {

  public static final String CHANNEL = "languify:realtime";
  private static final Logger log = LoggerFactory.getLogger(RealtimePublisher.class);

  private final StringRedisTemplate redis;
  private final ObjectMapper objectMapper;

  public RealtimePublisher(StringRedisTemplate redis, ObjectMapper objectMapper) {
    this.redis = redis;
    this.objectMapper = objectMapper;
  }

  /** Evento para todos os subscritores de uma conversa. */
  public void publishToConversation(RealtimeEvent event) {
    publish(new RealtimeEnvelope(
        RealtimeEvent.conversationTopic(event.conversationId()), null,
        objectMapper.valueToTree(event)));
  }

  /** Evento para um utilizador específico (chega a /user/queue/events em todos os seus dispositivos). */
  public void publishToUser(UUID userId, RealtimeEvent event) {
    publish(new RealtimeEnvelope("/queue/events", userId.toString(), objectMapper.valueToTree(event)));
  }

  private void publish(RealtimeEnvelope envelope) {
    try {
      redis.convertAndSend(CHANNEL, objectMapper.writeValueAsString(envelope));
    } catch (JsonProcessingException | DataAccessException e) {
      // O evento perde-se, mas a mensagem já está guardada na BD: a app vê-a ao recarregar.
      log.error("Falha a publicar evento de tempo real: {}", e.getMessage());
    }
  }
}
