package com.joshuacamilo.languify.translation;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.joshuacamilo.languify.language.SupportedLanguage;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.util.HexFormat;
import java.util.Optional;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Component;

/**
 * Cache de traduções no Redis.
 *
 * <p>Frases como "Olá", "Obrigado" ou "Quanto custa?" repetem-se imenso. Guardar a tradução poupa
 * dinheiro (as APIs cobram por caractere) e tempo (~1 ms em vez de ~300 ms).
 *
 * <p>A chave é um hash SHA-256 de (origem, destino, texto), para não guardar o texto das
 * mensagens no nome da chave. Só se usa cache em pedidos SEM contexto: com contexto a tradução
 * pode mudar consoante a conversa.
 */
@Component
public class TranslationCache {

  private static final Logger log = LoggerFactory.getLogger(TranslationCache.class);

  private final StringRedisTemplate redis;
  private final ObjectMapper objectMapper;
  private final TranslationProperties properties;

  public TranslationCache(
      StringRedisTemplate redis, ObjectMapper objectMapper, TranslationProperties properties) {
    this.redis = redis;
    this.objectMapper = objectMapper;
    this.properties = properties;
  }

  public Optional<CachedTranslation> get(TranslationRequest request) {
    try {
      String json = redis.opsForValue().get(key(request));
      return json == null
          ? Optional.empty()
          : Optional.of(objectMapper.readValue(json, CachedTranslation.class));
    } catch (Exception e) {
      log.debug("Cache de tradução indisponível: {}", e.getMessage());
      return Optional.empty();
    }
  }

  public void put(TranslationRequest request, TranslationResult result, String provider) {
    try {
      CachedTranslation value =
          new CachedTranslation(result.text(), result.detectedSource(), provider);
      redis
          .opsForValue()
          .set(key(request), objectMapper.writeValueAsString(value), properties.cacheTtl());
    } catch (Exception e) {
      log.debug("Não foi possível guardar a tradução em cache: {}", e.getMessage());
    }
  }

  private static String key(TranslationRequest request) {
    String source = request.source() == null ? "auto" : request.source().code();
    String raw = source + "|" + request.target().code() + "|" + request.text();
    return "tr:" + sha256(raw);
  }

  private static String sha256(String value) {
    try {
      MessageDigest digest = MessageDigest.getInstance("SHA-256");
      return HexFormat.of().formatHex(digest.digest(value.getBytes(StandardCharsets.UTF_8)));
    } catch (NoSuchAlgorithmException e) {
      throw new IllegalStateException("SHA-256 não disponível", e);
    }
  }

  /** O que fica guardado no Redis (em JSON). */
  public record CachedTranslation(String text, SupportedLanguage detectedSource, String provider) {}
}
