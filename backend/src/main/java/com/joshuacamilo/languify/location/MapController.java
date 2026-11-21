package com.joshuacamilo.languify.location;

import com.joshuacamilo.languify.common.error.ApiException;
import com.joshuacamilo.languify.common.security.CurrentUserId;
import com.joshuacamilo.languify.conversation.ConversationFilter;
import com.joshuacamilo.languify.conversation.ConversationService;
import com.joshuacamilo.languify.conversation.ConversationType;
import com.joshuacamilo.languify.conversation.dto.ConversationResponse;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import java.util.List;
import java.util.UUID;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * Mapa e estatísticas das conversas do utilizador ("o mapa das tuas experiências").
 *
 * <p>Cada utilizador só vê as conversas em que participou.
 */
@RestController
@RequestMapping("/api/v1/map")
@Tag(name = "Mapa")
public class MapController {

  private final MapQueries mapQueries;
  private final ConversationService conversationService;

  public MapController(MapQueries mapQueries, ConversationService conversationService) {
    this.mapQueries = mapQueries;
    this.conversationService = conversationService;
  }

  /**
   * Clusters dentro da área visível do mapa.
   *
   * @param zoom nível de zoom do mapa (0 = mundo inteiro, 18 = rua). Mais zoom → células mais
   *     pequenas → mais clusters e mais pequenos.
   */
  @GetMapping("/clusters")
  @Operation(summary = "Conversas agrupadas por zona, na área visível do mapa")
  public List<MapQueries.MapCluster> clusters(
      @CurrentUserId UUID userId,
      @RequestParam double minLat,
      @RequestParam double minLng,
      @RequestParam double maxLat,
      @RequestParam double maxLng,
      @RequestParam(defaultValue = "5") int zoom,
      @RequestParam(required = false) ConversationType type,
      @RequestParam(required = false) String q) {
    requireValidBounds(minLat, minLng, maxLat, maxLng);
    int safeZoom = Math.min(Math.max(zoom, 0), 20);
    // Cada nível de zoom divide o tamanho da célula por 2. Ao zoom 0 a célula tem 45°.
    double cellSize = Math.max(45.0 / Math.pow(2, safeZoom), 0.0005);
    return mapQueries.clusters(
        userId, new ConversationFilter(type, q), minLat, minLng, maxLat, maxLng, cellSize);
  }

  /**
   * As conversas de uma zona: a app chama isto com o {@code bounds} de um cluster quando se toca no
   * círculo, para mostrar o cartão "Madrid, Espanha · 5 conversas".
   */
  @GetMapping("/conversations")
  @Operation(summary = "Conversas dentro de um retângulo do mapa (mais recentes primeiro)")
  public List<ConversationResponse> conversations(
      @CurrentUserId UUID userId,
      @RequestParam double minLat,
      @RequestParam double minLng,
      @RequestParam double maxLat,
      @RequestParam double maxLng,
      @RequestParam(required = false) ConversationType type,
      @RequestParam(required = false) String q,
      @RequestParam(defaultValue = "20") int limit) {
    requireValidBounds(minLat, minLng, maxLat, maxLng);
    // Uma pequena margem (~10 m) para não perder pontos exatamente no limite por arredondamentos.
    double e = 0.0001;
    return conversationService.listInBounds(
        userId, new ConversationFilter(type, q), minLat - e, minLng - e, maxLat + e, maxLng + e, limit);
  }

  private static void requireValidBounds(double minLat, double minLng, double maxLat, double maxLng) {
    if (minLat > maxLat || minLng > maxLng) {
      throw ApiException.badRequest("Área do mapa inválida");
    }
  }

  @GetMapping("/nearby")
  @Operation(summary = "Conversas num raio à volta de um ponto")
  public List<MapQueries.NearbyConversation> nearby(
      @CurrentUserId UUID userId,
      @RequestParam double lat,
      @RequestParam double lng,
      @RequestParam(defaultValue = "5") double radiusKm) {
    double radius = Math.min(Math.max(radiusKm, 0.1), 500) * 1000;
    return mapQueries.nearby(userId, lat, lng, radius, 50);
  }

  @GetMapping("/stats")
  @Operation(summary = "Estatísticas: conversas, mensagens, países e línguas")
  public MapQueries.MapStats stats(@CurrentUserId UUID userId) {
    return mapQueries.stats(userId);
  }
}
