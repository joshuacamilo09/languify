package com.joshuacamilo.languify.agent;

import org.springframework.ai.chat.client.ChatClient;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

/**
 * Cria o {@link ChatClient} do Spring AI.
 *
 * <p>O {@code ChatClient.Builder} é configurado automaticamente pelo Spring AI a partir de {@code
 * spring.ai.openai.*} (chave, URL, modelo). Como a API é "compatível com OpenAI", o mesmo código
 * funciona com OpenAI, Groq, Together ou um Ollama a correr no teu portátil.
 */
@Configuration
public class AgentConfig {

  @Bean
  public ChatClient chatClient(ChatClient.Builder builder) {
    return builder.build();
  }
}
