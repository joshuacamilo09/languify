package com.joshuacamilo.languify.conversation;

import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

/** Acesso à tabela {@code conversations}. */
public interface ConversationRepository extends JpaRepository<Conversation, UUID> {

  /**
   * Conversas em que o utilizador participa, das mais ativas para as menos ativas.
   *
   * <p>Os participantes de cada conversa são carregados depois, em lote (default_batch_fetch_size
   * no application.yml), em vez de uma query por conversa.
   */
  @Query(
      value =
          """
          SELECT c FROM Conversation c
          WHERE EXISTS (SELECT p FROM Participant p WHERE p.conversation = c AND p.user.id = :userId)
          ORDER BY COALESCE(c.lastMessageAt, c.createdAt) DESC
          """,
      countQuery =
          """
          SELECT COUNT(c) FROM Conversation c
          WHERE EXISTS (SELECT p FROM Participant p WHERE p.conversation = c AND p.user.id = :userId)
          """)
  Page<Conversation> findPageForUser(@Param("userId") UUID userId, Pageable pageable);

  /** Todas as conversas de um utilizador (exportação de dados). */
  @Query(
      """
      SELECT c FROM Conversation c
      WHERE EXISTS (SELECT p FROM Participant p WHERE p.conversation = c AND p.user.id = :userId)
      ORDER BY c.createdAt
      """)
  List<Conversation> findAllForUser(@Param("userId") UUID userId);

  /** Conversa ativa entre dois utilizadores, para não criar duplicados. */
  @Query(
      """
      SELECT c FROM Conversation c
      WHERE c.type = :type AND c.status = :status
        AND EXISTS (SELECT p1 FROM Participant p1 WHERE p1.conversation = c AND p1.user.id = :userA)
        AND EXISTS (SELECT p2 FROM Participant p2 WHERE p2.conversation = c AND p2.user.id = :userB)
      """)
  List<Conversation> findBetweenUsers(
      @Param("userA") UUID userA,
      @Param("userB") UUID userB,
      @Param("type") ConversationType type,
      @Param("status") ConversationStatus status);

  /** Carrega a conversa já com os participantes (uma só query com JOIN). */
  @EntityGraph(attributePaths = "participants")
  Optional<Conversation> findWithParticipantsById(UUID id);

  /** Atualiza a data da última mensagem sem carregar a entidade. */
  @Modifying
  @Query("UPDATE Conversation c SET c.lastMessageAt = :when WHERE c.id = :id")
  void touchLastMessage(@Param("id") UUID id, @Param("when") Instant when);

  /** RGPD: quando o utilizador retira o consentimento, apagamos as localizações que guardámos. */
  @Modifying
  @Query(
      """
      UPDATE Conversation c
      SET c.latitude = NULL, c.longitude = NULL, c.city = NULL, c.country = NULL
      WHERE c.createdBy.id = :userId
      """)
  int clearLocationForCreator(@Param("userId") UUID userId);

  /**
   * Apaga as conversas de um tipo criadas por um utilizador (usado ao eliminar a conta). As FKs com
   * ON DELETE CASCADE apagam participantes e mensagens.
   */
  @Modifying
  @Query("DELETE FROM Conversation c WHERE c.createdBy.id = :userId AND c.type = :type")
  int deleteCreatedBy(@Param("userId") UUID userId, @Param("type") ConversationType type);
}
