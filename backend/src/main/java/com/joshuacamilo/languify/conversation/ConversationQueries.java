package com.joshuacamilo.languify.conversation;

import com.joshuacamilo.languify.conversation.dto.MessageSearchResult;
import com.joshuacamilo.languify.language.SupportedLanguage;
import java.util.Collection;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/**
 * Queries SQL "à mão" que não encaixam bem no JPA: contagens agregadas e pesquisa full-text.
 *
 * <p>Usa o {@link JdbcClient} (Spring 6.1): SQL direto, parâmetros com nome e mapeamento simples
 * para records. Para leituras de relatório é mais claro e mais rápido do que forçar o JPA.
 */
@Repository
public class ConversationQueries {

  private final JdbcClient jdbc;

  public ConversationQueries(JdbcClient jdbc) {
    this.jdbc = jdbc;
  }

  /**
   * Número de mensagens não lidas por conversa, para um utilizador: mensagens que não foram
   * enviadas por ele e chegaram depois do seu {@code last_read_at}.
   */
  public Map<UUID, Long> unreadCounts(UUID userId, Collection<UUID> conversationIds) {
    Map<UUID, Long> result = new HashMap<>();
    if (conversationIds.isEmpty()) {
      return result;
    }
    List<UnreadRow> rows =
        jdbc.sql(
            """
            SELECT m.conversation_id AS conversation_id, COUNT(*) AS unread
            FROM messages m
            JOIN participants me
              ON me.conversation_id = m.conversation_id AND me.user_id = :userId
            WHERE m.conversation_id IN (:ids)
              AND m.sender_participant_id <> me.id
              AND (me.last_read_at IS NULL OR m.created_at > me.last_read_at)
            GROUP BY m.conversation_id
            """)
        .param("userId", userId)
        .param("ids", conversationIds)
        .query(
            (rs, rowNum) ->
                new UnreadRow(rs.getObject("conversation_id", UUID.class), rs.getLong("unread")))
        .list();
    rows.forEach(row -> result.put(row.conversationId(), row.unread()));
    return result;
  }

  private record UnreadRow(UUID conversationId, long unread) {}

  /** Número total de mensagens de cada conversa (detalhe, histórico e mapa mostram-no). */
  public Map<UUID, Long> messageCounts(Collection<UUID> conversationIds) {
    Map<UUID, Long> result = new HashMap<>();
    if (conversationIds.isEmpty()) {
      return result;
    }
    jdbc.sql(
            """
            SELECT m.conversation_id AS conversation_id, COUNT(*) AS total
            FROM messages m
            WHERE m.conversation_id IN (:ids)
            GROUP BY m.conversation_id
            """)
        .param("ids", conversationIds)
        .query(
            (rs, rowNum) ->
                new UnreadRow(rs.getObject("conversation_id", UUID.class), rs.getLong("total")))
        .list()
        .forEach(row -> result.put(row.conversationId(), row.unread()));
    return result;
  }

  // ---------------------------------------------------------------------------------------------
  // Listagem filtrada (histórico e mapa)
  // ---------------------------------------------------------------------------------------------

  /** Uma página de ids, já ordenada (mais recente primeiro), e o total para a paginação. */
  public record IdPage(List<UUID> ids, long total) {}

  /**
   * Ids das conversas do utilizador que passam o filtro, da mais recente para a mais antiga.
   *
   * <p>Devolve só ids: quem chama carrega depois as entidades pelo JPA (com os participantes em
   * lote) e monta as respostas. Assim o SQL dinâmico fica aqui e o mapeamento fica num só sítio.
   */
  public IdPage findConversationIds(UUID userId, ConversationFilter filter, int offset, int limit) {
    Map<String, Object> params = new HashMap<>();
    String where = filterClause(userId, filter, params);

    long total =
        jdbc.sql("SELECT COUNT(*) FROM conversations c WHERE " + where)
            .params(params)
            .query(Long.class)
            .single();

    params.put("offset", offset);
    params.put("limit", limit);
    List<UUID> ids =
        jdbc.sql(
                "SELECT c.id FROM conversations c WHERE "
                    + where
                    + " ORDER BY COALESCE(c.last_message_at, c.created_at) DESC, c.id"
                    + " OFFSET :offset LIMIT :limit")
            .params(params)
            .query((rs, rowNum) -> rs.getObject("id", UUID.class))
            .list();
    return new IdPage(ids, total);
  }

  /** Ids das conversas (com local) dentro de um retângulo do mapa, mais recentes primeiro. */
  public List<UUID> findConversationIdsInBounds(
      UUID userId,
      ConversationFilter filter,
      double minLat,
      double minLng,
      double maxLat,
      double maxLng,
      int limit) {
    Map<String, Object> params = new HashMap<>();
    String where = filterClause(userId, filter, params);
    params.put("minLat", minLat);
    params.put("maxLat", maxLat);
    params.put("minLng", minLng);
    params.put("maxLng", maxLng);
    params.put("limit", limit);
    return jdbc.sql(
            "SELECT c.id FROM conversations c WHERE "
                + where
                + " AND c.latitude BETWEEN :minLat AND :maxLat"
                + " AND c.longitude BETWEEN :minLng AND :maxLng"
                + " ORDER BY c.created_at DESC LIMIT :limit")
        .params(params)
        .query((rs, rowNum) -> rs.getObject("id", UUID.class))
        .list();
  }

  /**
   * Monta o WHERE comum: "é participante" + filtros opcionais. Os valores vão sempre como
   * parâmetros (nunca concatenados), por isso não há SQL injection mesmo com SQL dinâmico — só a
   * ESTRUTURA muda consoante os filtros presentes.
   */
  public static String filterClause(UUID userId, ConversationFilter filter, Map<String, Object> params) {
    StringBuilder where =
        new StringBuilder(
            "EXISTS (SELECT 1 FROM participants me"
                + " WHERE me.conversation_id = c.id AND me.user_id = :userId)");
    params.put("userId", userId);

    if (filter.type() != null) {
      where.append(" AND c.type = :type");
      params.put("type", filter.type().name());
    }
    if (filter.hasQuery()) {
      params.put("like", filter.likePattern());
      where.append(" AND (c.city ILIKE :like OR c.country ILIKE :like");
      where.append(
          " OR EXISTS (SELECT 1 FROM participants px WHERE px.conversation_id = c.id"
              + " AND (px.display_name ILIKE :like");
      List<String> languages = filter.matchingLanguages().stream().map(l -> l.code()).toList();
      if (!languages.isEmpty()) {
        where.append(" OR px.language IN (:languages)");
        params.put("languages", languages);
      }
      where.append(")))");
    }
    return where.toString();
  }

  /**
   * Pesquisa full-text nas mensagens das conversas do utilizador.
   *
   * <p>{@code websearch_to_tsquery} aceita a sintaxe "tipo Google": palavras, "frases entre
   * aspas" e -exclusões. {@code ts_rank} ordena pela relevância.
   */
  public List<MessageSearchResult> searchMessages(UUID userId, String query, int limit) {
    return jdbc.sql(
            """
            SELECT m.id, m.conversation_id, m.original_text, m.translated_text,
                   m.original_language, m.target_language, m.created_at,
                   ts_rank(m.search_vector, q) AS rank,
                   (SELECT p2.display_name FROM participants p2
                     WHERE p2.conversation_id = m.conversation_id
                       AND (p2.user_id IS NULL OR p2.user_id <> :userId)
                     ORDER BY p2.joined_at LIMIT 1) AS other_name
            FROM messages m, websearch_to_tsquery('simple', :query) q
            WHERE m.search_vector @@ q
              AND EXISTS (SELECT 1 FROM participants me
                          WHERE me.conversation_id = m.conversation_id AND me.user_id = :userId)
            ORDER BY rank DESC, m.created_at DESC
            LIMIT :limit
            """)
        .param("userId", userId)
        .param("query", query)
        .param("limit", limit)
        .query(
            (rs, rowNum) ->
                new MessageSearchResult(
                    rs.getObject("id", UUID.class),
                    rs.getObject("conversation_id", UUID.class),
                    rs.getString("other_name"),
                    rs.getString("original_text"),
                    SupportedLanguage.fromCode(rs.getString("original_language")),
                    rs.getString("translated_text"),
                    SupportedLanguage.fromCode(rs.getString("target_language")),
                    rs.getTimestamp("created_at").toInstant(),
                    rs.getDouble("rank")))
        .list();
  }
}
