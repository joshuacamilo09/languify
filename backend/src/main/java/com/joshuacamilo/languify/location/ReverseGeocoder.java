package com.joshuacamilo.languify.location;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import java.time.Duration;
import java.util.Locale;
import java.util.Optional;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.dao.DataAccessException;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.http.HttpHeaders;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;

/**
 * Converte coordenadas em cidade/país com o Nominatim (OpenStreetMap).
 *
 * <p>Os resultados ficam em cache no Redis durante 30 dias, por "quadrícula" de ~1 km (2 casas
 * decimais). Assim várias conversas no mesmo sítio só fazem um pedido externo, e respeitamos o
 * limite de utilização do Nominatim.
 *
 * <p>Qualquer falha devolve vazio: a localização é um extra e nunca pode impedir de criar uma
 * conversa.
 */
@Component
public class ReverseGeocoder {

  private static final Logger log = LoggerFactory.getLogger(ReverseGeocoder.class);
  private static final Duration CACHE_TTL = Duration.ofDays(30);
  private static final String SEPARATOR = "\u001F";

  private final LocationProperties properties;
  private final StringRedisTemplate redis;
  private final RestClient client;

  public ReverseGeocoder(
      LocationProperties properties, StringRedisTemplate redis, RestClient.Builder builder) {
    this.properties = properties;
    this.redis = redis;
    this.client =
        builder
            .baseUrl(properties.nominatimUrl())
            .defaultHeader(HttpHeaders.USER_AGENT, properties.userAgent())
            .build();
  }

  public Optional<Place> reverse(double latitude, double longitude) {
    if (!properties.reverseGeocodingEnabled()) {
      return Optional.empty();
    }
    String cacheKey = String.format(Locale.ROOT, "geo:%.2f:%.2f", latitude, longitude);

    Optional<Place> cached = readCache(cacheKey);
    if (cached.isPresent()) {
      return cached;
    }

    try {
      NominatimResponse response =
          client
              .get()
              .uri(
                  uri ->
                      uri.path("/reverse")
                          .queryParam("format", "jsonv2")
                          .queryParam("lat", latitude)
                          .queryParam("lon", longitude)
                          .queryParam("zoom", 10)
                          .queryParam("accept-language", "en")
                          .build())
              .retrieve()
              .body(NominatimResponse.class);

      if (response == null || response.address() == null) {
        return Optional.empty();
      }
      Place place = new Place(response.address().bestCity(), response.address().country());
      writeCache(cacheKey, place);
      return Optional.of(place);
    } catch (Exception e) {
      log.warn("Geocodificação inversa falhou: {}", e.getMessage());
      return Optional.empty();
    }
  }

  private Optional<Place> readCache(String key) {
    try {
      String value = redis.opsForValue().get(key);
      if (value == null) {
        return Optional.empty();
      }
      String[] parts = value.split(SEPARATOR, -1);
      return Optional.of(new Place(emptyToNull(parts[0]), parts.length > 1 ? emptyToNull(parts[1]) : null));
    } catch (DataAccessException e) {
      return Optional.empty();
    }
  }

  private void writeCache(String key, Place place) {
    try {
      String value = nullToEmpty(place.city()) + SEPARATOR + nullToEmpty(place.country());
      redis.opsForValue().set(key, value, CACHE_TTL);
    } catch (DataAccessException e) {
      log.debug("Não foi possível guardar a geocodificação em cache: {}", e.getMessage());
    }
  }

  private static String emptyToNull(String value) {
    return value == null || value.isEmpty() ? null : value;
  }

  private static String nullToEmpty(String value) {
    return value == null ? "" : value;
  }

  /** Cidade e país (qualquer um pode ser null). */
  public record Place(String city, String country) {}

  /** Só os campos da resposta do Nominatim que nos interessam. */
  @JsonIgnoreProperties(ignoreUnknown = true)
  record NominatimResponse(Address address) {}

  @JsonIgnoreProperties(ignoreUnknown = true)
  record Address(String city, String town, String village, String municipality, String country) {

    /** O Nominatim usa campos diferentes conforme o tamanho da localidade. */
    String bestCity() {
      if (city != null) {
        return city;
      }
      if (town != null) {
        return town;
      }
      if (village != null) {
        return village;
      }
      return municipality;
    }
  }
}
