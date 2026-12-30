package com.joshuacamilo.languify.location;

import java.time.Instant;
import com.joshuacamilo.languify.conversation.ConversationFilter;
import com.joshuacamilo.languify.conversation.ConversationQueries;
import java.util.Arrays;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/**
 * Consultas geográficas com PostGIS para o mapa de conversas.
 *
 * <p>Funções PostGIS usadas:
 *
 * <ul>
 *   <li>{@code ST_SnapToGrid}: "encaixa" pontos numa grelha → agrupa conversas próximas em clusters
 *       (com zoom afastado, Lisboa inteira vira um só círculo com um número).
 *   <li>{@code ST_Centroid(ST_Collect(...))}: centro de cada cluster.
 *   <li>{@code ST_DWithin} / {@code ST_Distance}: conversas num raio, ordenadas por distância (usa o
 *       índice GiST da migração V2).
 * </ul>
 */
@Repository
public class MapQueries {

  private final JdbcClient jdbc;

  public MapQueries(JdbcClient jdbc) {
    this.jdbc = jdbc;
  }

  /**
   * Agrupa as conversas visíveis em clusters. Cada cluster traz também o retângulo que cobre as
   * suas conversas ({@code ST_Extent}), para a app pedir depois a lista exata de conversas desse
   * círculo ({@code GET /map/conversations}).
   */
  public List<MapCluster> clusters(
      UUID userId,
      ConversationFilter filter,
      double minLat,
      double minLng,
      double maxLat,
      double maxLng,
      double cellSize) {
    Map<String, Object> params = new HashMap<>();
    String where = ConversationQueries.filterClause(userId, filter, params);
    params.put("minLat", minLat);
    params.put("maxLat", maxLat);
    params.put("minLng", minLng);
    params.put("maxLng", maxLng);
    params.put("cell", cellSize);
    return jdbc.sql(
            """
            SELECT ST_Y(ST_Centroid(ST_Collect(c.location::geometry))) AS lat,
                   ST_X(ST_Centroid(ST_Collect(c.location::geometry))) AS lng,
                   MIN(c.latitude) AS min_lat, MIN(c.longitude) AS min_lng,
                   MAX(c.latitude) AS max_lat, MAX(c.longitude) AS max_lng,
                   COUNT(*) AS total,
                   (array_agg(c.id ORDER BY c.created_at DESC))[1] AS latest_id,
                   (array_agg(c.city ORDER BY c.created_at DESC))[1] AS city,
                   (array_agg(c.country ORDER BY c.created_at DESC))[1] AS country
            FROM conversations c
            WHERE c.location IS NOT NULL
              AND c.latitude BETWEEN :minLat AND :maxLat
              AND c.longitude BETWEEN :minLng AND :maxLng
              AND\s"""
                + where
                + """

            GROUP BY ST_SnapToGrid(c.location::geometry, :cell)
            """)
        .params(params)
        .query(
            (rs, rowNum) ->
                new MapCluster(
                    rs.getDouble("lat"),
                    rs.getDouble("lng"),
                    rs.getLong("total"),
                    rs.getObject("latest_id", UUID.class),
                    rs.getString("city"),
                    rs.getString("country"),
                    new Bounds(
                        rs.getDouble("min_lat"),
                        rs.getDouble("min_lng"),
                        rs.getDouble("max_lat"),
                        rs.getDouble("max_lng"))))
        .list();
  }

  public List<NearbyConversation> nearby(
      UUID userId, double latitude, double longitude, double radiusMeters, int limit) {
    return jdbc.sql(
            """
            SELECT c.id, c.city, c.country, c.created_at,
                   ST_Distance(c.location, ST_SetSRID(ST_MakePoint(:lng, :lat), 4326)::geography) AS distance,
                   (SELECT string_agg(DISTINCT p.language, ',') FROM participants p
                     WHERE p.conversation_id = c.id) AS languages
            FROM conversations c
            WHERE c.location IS NOT NULL
              AND ST_DWithin(c.location, ST_SetSRID(ST_MakePoint(:lng, :lat), 4326)::geography, :radius)
              AND EXISTS (SELECT 1 FROM participants me
                          WHERE me.conversation_id = c.id AND me.user_id = :userId)
            ORDER BY distance
            LIMIT :limit
            """)
        .param("userId", userId)
        .param("lat", latitude)
        .param("lng", longitude)
        .param("radius", radiusMeters)
        .param("limit", limit)
        .query(
            (rs, rowNum) -> {
              String languages = rs.getString("languages");
              return new NearbyConversation(
                  rs.getObject("id", UUID.class),
                  rs.getString("city"),
                  rs.getString("country"),
                  rs.getTimestamp("created_at").toInstant(),
                  rs.getDouble("distance"),
                  languages == null ? List.of() : Arrays.asList(languages.split(",")));
            })
        .list();
  }

  public MapStats stats(UUID userId) {
    String member =
        "EXISTS (SELECT 1 FROM participants me WHERE me.conversation_id = c.id AND me.user_id = :userId)";

    long conversations =
        jdbc.sql("SELECT COUNT(*) FROM conversations c WHERE " + member)
            .param("userId", userId)
            .query(Long.class)
            .single();
    long messages =
        jdbc.sql(
                "SELECT COUNT(*) FROM messages m JOIN conversations c ON c.id = m.conversation_id WHERE "
                    + member)
            .param("userId", userId)
            .query(Long.class)
            .single();
    List<String> countries =
        jdbc.sql(
                "SELECT DISTINCT c.country FROM conversations c WHERE c.country IS NOT NULL AND "
                    + member
                    + " ORDER BY 1")
            .param("userId", userId)
            .query(String.class)
            .list();
    List<String> languages =
        jdbc.sql(
                "SELECT DISTINCT p.language FROM participants p"
                    + " JOIN conversations c ON c.id = p.conversation_id WHERE "
                    + member
                    + " ORDER BY 1")
            .param("userId", userId)
            .query(String.class)
            .list();

    return new MapStats(conversations, messages, countries, languages);
  }

  /** Um círculo no mapa: N conversas perto deste ponto. */
  public record MapCluster(
      double latitude,
      double longitude,
      long count,
      UUID latestConversationId,
      String city,
      String country,
      Bounds bounds) {}

  /** Retângulo (em graus) que contém todas as conversas de um cluster. */
  public record Bounds(double minLat, double minLng, double maxLat, double maxLng) {}

  public record NearbyConversation(
      UUID conversationId,
      String city,
      String country,
      Instant createdAt,
      double distanceMeters,
      List<String> languages) {}

  public record MapStats(
      long totalConversations, long totalMessages, List<String> countries, List<String> languages) {}
}
