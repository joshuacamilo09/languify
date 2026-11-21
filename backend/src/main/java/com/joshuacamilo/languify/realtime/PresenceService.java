package com.joshuacamilo.languify.realtime;

import java.util.Collection;
import java.util.HashMap;
import java.util.Map;
import java.util.UUID;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.dao.DataAccessException;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Service;

/**
 * Quem está online, guardado no Redis (partilhado por todas as instâncias).
 *
 * <p>Para cada utilizador há um SET {@code presence:{userId}} com os ids das suas sessões
 * WebSocket (pode ter a app aberta em 2 dispositivos). Online = o SET tem pelo menos 1 sessão.
 *
 * <p>O SET tem um TTL renovado pelos pings da app. Se uma instância da API morrer sem avisar, as
 * sessões dela desaparecem sozinhas quando o TTL acaba, e ninguém fica "online para sempre".
 */
@Service
public class PresenceService {

  private static final Logger log = LoggerFactory.getLogger(PresenceService.class);

  private final StringRedisTemplate redis;
  private final RealtimeProperties properties;

  public PresenceService(StringRedisTemplate redis, RealtimeProperties properties) {
    this.redis = redis;
    this.properties = properties;
  }

  public void connected(UUID userId, String sessionId) {
    try {
      redis.opsForSet().add(key(userId), sessionId);
      redis.expire(key(userId), properties.presenceTtl());
    } catch (DataAccessException e) {
      log.warn("Presença indisponível: {}", e.getMessage());
    }
  }

  /** Chamado pelo ping periódico da app. */
  public void refresh(UUID userId) {
    try {
      redis.expire(key(userId), properties.presenceTtl());
    } catch (DataAccessException e) {
      log.warn("Presença indisponível: {}", e.getMessage());
    }
  }

  public void disconnected(UUID userId, String sessionId) {
    try {
      redis.opsForSet().remove(key(userId), sessionId);
    } catch (DataAccessException e) {
      log.warn("Presença indisponível: {}", e.getMessage());
    }
  }

  public boolean isOnline(UUID userId) {
    if (userId == null) {
      return false;
    }
    try {
      Long size = redis.opsForSet().size(key(userId));
      return size != null && size > 0;
    } catch (DataAccessException e) {
      return false;
    }
  }

  public Map<UUID, Boolean> onlineStatus(Collection<UUID> userIds) {
    Map<UUID, Boolean> result = new HashMap<>();
    for (UUID userId : userIds) {
      if (userId != null) {
        result.put(userId, isOnline(userId));
      }
    }
    return result;
  }

  private static String key(UUID userId) {
    return "presence:" + userId;
  }
}
