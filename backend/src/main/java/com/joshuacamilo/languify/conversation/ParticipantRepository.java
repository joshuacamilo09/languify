package com.joshuacamilo.languify.conversation;

import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

/**
 * Acesso à tabela {@code participants}.
 *
 * <p>O {@code _} nos nomes dos métodos diz ao Spring Data para "entrar" na relação: {@code
 * Conversation_Id} = {@code participant.conversation.id}.
 */
public interface ParticipantRepository extends JpaRepository<Participant, UUID> {

  /** A peça central da autorização: "este utilizador faz parte desta conversa?". */
  Optional<Participant> findByConversation_IdAndUser_Id(UUID conversationId, UUID userId);

  boolean existsByConversation_IdAndUser_Id(UUID conversationId, UUID userId);

  /** Mantém o nome mostrado nas conversas atualizado quando o utilizador muda o nome. */
  @Modifying
  @Query("UPDATE Participant p SET p.displayName = :name WHERE p.user.id = :userId")
  int updateDisplayNameForUser(@Param("userId") UUID userId, @Param("name") String name);
}
