package com.joshuacamilo.languify.speech;

import com.joshuacamilo.languify.language.SupportedLanguage;

/**
 * Contrato de um serviço de reconhecimento de voz (Speech-To-Text).
 *
 * <p>Só existe UMA implementação ativa de cada vez, escolhida por {@code languify.speech.provider}
 * (ver {@code @ConditionalOnProperty} nas implementações).
 */
public interface SpeechToTextProvider {

  String name();

  /**
   * @param languageHint a língua em que a pessoa está a falar. Dar a dica melhora muito a
   *     precisão e a velocidade do Whisper.
   */
  TranscriptionResult transcribe(AudioInput audio, SupportedLanguage languageHint);
}
