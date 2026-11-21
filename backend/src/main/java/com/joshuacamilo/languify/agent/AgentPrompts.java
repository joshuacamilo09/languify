package com.joshuacamilo.languify.agent;

import java.io.IOException;
import java.io.UncheckedIOException;
import java.nio.charset.StandardCharsets;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.io.Resource;
import org.springframework.stereotype.Component;

/**
 * Prompts de sistema do agente, lidos de {@code src/main/resources/prompts/}.
 *
 * <p>Ficam em ficheiros (e não em Strings no código) para se poderem rever e versionar como
 * qualquer outro texto. Mudar um prompt é uma alteração visível no git.
 */
@Component
public class AgentPrompts {

  private final String translate;
  private final String explain;
  private final String suggest;
  private final String summarize;

  public AgentPrompts(
      @Value("classpath:prompts/translate-with-context.st") Resource translate,
      @Value("classpath:prompts/explain-message.st") Resource explain,
      @Value("classpath:prompts/suggest-replies.st") Resource suggest,
      @Value("classpath:prompts/summarize-conversation.st") Resource summarize) {
    this.translate = read(translate);
    this.explain = read(explain);
    this.suggest = read(suggest);
    this.summarize = read(summarize);
  }

  private static String read(Resource resource) {
    try {
      return resource.getContentAsString(StandardCharsets.UTF_8);
    } catch (IOException e) {
      throw new UncheckedIOException("Não foi possível ler o prompt " + resource.getFilename(), e);
    }
  }

  public String translate() {
    return translate;
  }

  public String explain() {
    return explain;
  }

  public String suggest() {
    return suggest;
  }

  public String summarize() {
    return summarize;
  }
}
