package com.joshuacamilo.languify.conversation;

import java.time.Instant;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

/** Acesso à tabela {@code messages}. */
public interface MessageRepository extends JpaRepository<Message, UUID> {

  /**
   * Mensagens de uma conversa anteriores a um instante, da mais recente para a mais antiga.
   * Base da paginação por cursor e do contexto do agente. O {@code Pageable} serve como LIMIT.
   */
  @Query(
      """
      SELECT m FROM Message m
      WHERE m.conversation.id = :conversationId AND m.createdAt < :before
      ORDER BY m.createdAt DESC
      """)
  List<Message> findBefore(
      @Param("conversationId") UUID conversationId,
      @Param("before") Instant before,
      Pageable pageable);

  /** Todas as mensagens por ordem cronológica (exportação de dados). */
  List<Message> findByConversation_IdOrderByCreatedAtAsc(UUID conversationId);

  /**
   * A última mensagem de cada conversa, numa só query.
   *
   * <p>{@code DISTINCT ON} é uma funcionalidade do PostgreSQL: fica com a primeira linha de cada
   * grupo segundo o ORDER BY, ou seja, a mais recente de cada conversa.
   */
  @Query(
      value =
          """
          SELECT DISTINCT ON (m.conversation_id) m.*
          FROM messages m
          WHERE m.conversation_id IN (:conversationIds)
          ORDER BY m.conversation_id, m.created_at DESC
          """,
      nativeQuery = true)
  List<Message> findLatestForConversations(
      @Param("conversationIds") Collection<UUID> conversationIds);
}
