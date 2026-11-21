package com.joshuacamilo.languify.speech;

import com.joshuacamilo.languify.common.error.ApiException;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.util.Arrays;
import org.springframework.stereotype.Component;
import org.springframework.web.multipart.MultipartFile;

/**
 * Valida os ficheiros de áudio enviados pelos utilizadores.
 *
 * <p>Nunca confiamos no nome nem no Content-Type que o cliente diz: qualquer pessoa pode enviar um
 * executável chamado "audio.m4a". Em vez disso lemos os primeiros bytes ("magic bytes"), que
 * identificam o formato real do ficheiro:
 *
 * <ul>
 *   <li>M4A/MP4/AAC: bytes 4–7 = "ftyp" (é o que o pacote {@code record} do Flutter grava)
 *   <li>WAV: começa por "RIFF" e tem "WAVE" nos bytes 8–11
 *   <li>OGG/Opus: começa por "OggS"
 *   <li>WebM: começa por 1A 45 DF A3
 *   <li>MP3: começa por "ID3" ou por um frame sync 0xFF 0xE?
 * </ul>
 */
@Component
public class AudioValidator {

  private final SpeechProperties properties;

  public AudioValidator(SpeechProperties properties) {
    this.properties = properties;
  }

  public AudioInput validate(MultipartFile file) {
    if (file == null || file.isEmpty()) {
      throw ApiException.badRequest("Ficheiro de áudio em falta");
    }
    if (file.getSize() > properties.maxFileSizeBytes()) {
      throw ApiException.payloadTooLarge("O áudio é demasiado grande");
    }
    byte[] bytes;
    try {
      bytes = file.getBytes();
    } catch (IOException e) {
      throw ApiException.badRequest("Não foi possível ler o áudio");
    }
    AudioFormat format = detect(bytes);
    if (format == null) {
      throw ApiException.badRequest("Formato de áudio não suportado (usa m4a, wav, ogg, webm ou mp3)");
    }
    return new AudioInput(bytes, "audio." + format.extension, format.contentType);
  }

  /** Deteta o formato pelos primeiros bytes. Público e estático para ser fácil de testar. */
  public static AudioFormat detect(byte[] b) {
    if (b.length < 12) {
      return null;
    }
    if (ascii(b, 4, 4).equals("ftyp")) {
      return AudioFormat.M4A;
    }
    if (ascii(b, 0, 4).equals("RIFF") && ascii(b, 8, 4).equals("WAVE")) {
      return AudioFormat.WAV;
    }
    if (ascii(b, 0, 4).equals("OggS")) {
      return AudioFormat.OGG;
    }
    if (Arrays.equals(Arrays.copyOfRange(b, 0, 4), new byte[] {0x1A, 0x45, (byte) 0xDF, (byte) 0xA3})) {
      return AudioFormat.WEBM;
    }
    if (ascii(b, 0, 3).equals("ID3") || ((b[0] & 0xFF) == 0xFF && (b[1] & 0xE0) == 0xE0)) {
      return AudioFormat.MP3;
    }
    return null;
  }

  private static String ascii(byte[] bytes, int offset, int length) {
    return new String(bytes, offset, length, StandardCharsets.US_ASCII);
  }

  /** Formatos aceites, com a extensão e o tipo MIME a usar no pedido ao STT. */
  public enum AudioFormat {
    M4A("m4a", "audio/mp4"),
    WAV("wav", "audio/wav"),
    OGG("ogg", "audio/ogg"),
    WEBM("webm", "audio/webm"),
    MP3("mp3", "audio/mpeg");

    final String extension;
    final String contentType;

    AudioFormat(String extension, String contentType) {
      this.extension = extension;
      this.contentType = contentType;
    }
  }
}
