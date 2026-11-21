package com.joshuacamilo.languify.common.ratelimit;

import java.time.Clock;
import java.time.Duration;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.dao.DataAccessException;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Component;

/**
 * Limitador de pedidos com Redis, algoritmo "janela fixa" (fixed window).
 *
 * <p>Como funciona: para cada (balde, chave, janela) há um contador no Redis. Cada pedido faz
 * {@code INCR}. No primeiro pedido da janela definimos um {@code EXPIRE}, para o contador
 * desaparecer sozinho. Se o contador passar o limite, o pedido é recusado até a janela acabar.
 *
 * <p>Exemplo de chave: {@code rl:api:3f2a...:1730650800} (balde "api", utilizador, início da
 * janela em segundos).
 *
 * <p>Porquê Redis e não memória? Com várias instâncias da API atrás de um load balancer, o limite
 * tem de ser partilhado; em memória cada instância contaria à parte.
 *
 * <p>Se o Redis falhar, deixamos passar (fail-open): é preferível a API continuar a funcionar sem
 * limites do que ficar em baixo por causa do limitador.
 */
@Component
public class RateLimiter {

  private static final Logger log = LoggerFactory.getLogger(RateLimiter.class);

  private final StringRedisTemplate redis;
  private final Clock clock;

  public RateLimiter(StringRedisTemplate redis, Clock clock) {
    this.redis = redis;
    this.clock = clock;
  }

  /**
   * Tenta consumir um pedido do balde.
   *
   * @param bucket nome lógico do limite (ex.: "auth", "api", "agent")
   * @param key quem está a fazer o pedido (id do utilizador ou IP)
   * @param limit máximo de pedidos por janela
   * @param window duração da janela
   */
  public RateLimitResult tryConsume(String bucket, String key, int limit, Duration window) {
    long windowSeconds = Math.max(1, window.toSeconds());
    long now = clock.instant().getEpochSecond();
    long windowStart = now - (now % windowSeconds);
    long retryAfter = windowStart + windowSeconds - now;
    String redisKey = "rl:" + bucket + ":" + key + ":" + windowStart;

    try {
      Long count = redis.opsForValue().increment(redisKey);
      if (count != null && count == 1L) {
        redis.expire(redisKey, window.plusSeconds(1));
      }
      long used = count == null ? 0 : count;
      boolean allowed = used <= limit;
      return new RateLimitResult(allowed, Math.max(0, limit - used), retryAfter);
    } catch (DataAccessException e) {
      log.warn("Rate limiter indisponível (Redis): {}. Pedido permitido.", e.getMessage());
      return new RateLimitResult(true, limit, 0);
    }
  }

  /**
   * Resultado de uma tentativa.
   *
   * @param allowed se o pedido pode prosseguir
   * @param remaining quantos pedidos ainda restam nesta janela
   * @param retryAfterSeconds quantos segundos faltam para a janela reiniciar
   */
  public record RateLimitResult(boolean allowed, long remaining, long retryAfterSeconds) {}
}
