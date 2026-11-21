package com.joshuacamilo.languify.agent;

import com.joshuacamilo.languify.language.SupportedLanguage;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

/** Acesso à tabela {@code agent_insights}. */
public interface AgentInsightRepository extends JpaRepository<AgentInsight, UUID> {

  Optional<AgentInsight> findFirstByMessageIdAndTypeAndLanguage(
      UUID messageId, InsightType type, SupportedLanguage language);

  Optional<AgentInsight> findFirstByConversationIdAndTypeAndLanguageOrderByCreatedAtDesc(
      UUID conversationId, InsightType type, SupportedLanguage language);
}
