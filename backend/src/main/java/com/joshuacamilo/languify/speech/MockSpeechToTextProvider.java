package com.joshuacamilo.languify.speech;

import com.joshuacamilo.languify.language.SupportedLanguage;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.stereotype.Component;

/**
 * STT falso para desenvolvimento: devolve sempre uma frase fixa na língua indicada.
 *
 * <p>Ativo por defeito ({@code matchIfMissing = true}) para a app funcionar sem chaves. Assim
 * consegues testar o fluxo de voz todo (gravar → enviar → traduzir → ouvir) no emulador.
 */
@Component
@ConditionalOnProperty(
    prefix = "languify.speech",
    name = "provider",
    havingValue = "mock",
    matchIfMissing = true)
public class MockSpeechToTextProvider implements SpeechToTextProvider {

  @Override
  public String name() {
    return "mock";
  }

  @Override
  public TranscriptionResult transcribe(AudioInput audio, SupportedLanguage languageHint) {
    String iso = languageHint == null ? "en" : languageHint.isoCode();
    String text =
        switch (iso) {
          case "pt" -> "Olá! Isto é uma mensagem de voz de teste.";
          case "es" -> "¡Hola! Este es un mensaje de voz de prueba.";
          case "fr" -> "Bonjour ! Ceci est un message vocal de test.";
          case "de" -> "Hallo! Das ist eine Test-Sprachnachricht.";
          case "it" -> "Ciao! Questo è un messaggio vocale di prova.";
          default -> "Hello! This is a test voice message.";
        };
    return new TranscriptionResult(text);
  }
}
