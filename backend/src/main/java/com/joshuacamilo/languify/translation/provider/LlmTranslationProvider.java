package com.joshuacamilo.languify.translation.provider;

import com.joshuacamilo.languify.agent.AgentPrompts;
import com.joshuacamilo.languify.agent.AgentProperties;
import com.joshuacamilo.languify.translation.TranslationProvider;
import com.joshuacamilo.languify.translation.TranslationRequest;
import com.joshuacamilo.languify.translation.TranslationResult;
import org.springframework.ai.chat.client.ChatClient;
import org.springframework.stereotype.Component;

/**
 * Tradução com contexto, feita por um modelo de linguagem (o "agente contextual").
 *
 * <p>Diferença para o DeepL: recebe as últimas mensagens da conversa. "Está fixe?" a seguir a
 * "Gostaste do concerto?" traduz-se de forma diferente do que a seguir a "O café está frio?".
 *
 * <p>Só é usado quando o pedido TEM contexto ({@link #supports}). Mensagens sem contexto (ex.: a
 * primeira da conversa) vão para o DeepL, que é mais barato e rápido.
 */
@Component
public class LlmTranslationProvider implements TranslationProvider {

  private final ChatClient chatClient;
  private final AgentProperties agentProperties;
  private final AgentPrompts prompts;

  public LlmTranslationProvider(
      ChatClient chatClient, AgentProperties agentProperties, AgentPrompts prompts) {
    this.chatClient = chatClient;
    this.agentProperties = agentProperties;
    this.prompts = prompts;
  }

  @Override
  public String name() {
    return "llm";
  }

  @Override
  public boolean isAvailable() {
    return agentProperties.enabled();
  }

  @Override
  public boolean supports(TranslationRequest request) {
    return request.hasContext();
  }

  @Override
  public TranslationResult translate(TranslationRequest request) {
    String source = request.source() == null ? "detetar automaticamente" : request.source().displayName();
    String userMessage =
        """
        Língua de origem: %s
        Língua de destino: %s

        <contexto>
        %s
        </contexto>

        <texto_a_traduzir>
        %s
        </texto_a_traduzir>
        """
            .formatted(
                source,
                request.target().displayName(),
                String.join("\n", request.context()),
                request.text());

    String translated =
        chatClient.prompt().system(prompts.translate()).user(userMessage).call().content();

    if (translated == null || translated.isBlank()) {
      throw new IllegalStateException("O modelo devolveu uma tradução vazia");
    }
    return new TranslationResult(translated.strip(), request.source());
  }
}
