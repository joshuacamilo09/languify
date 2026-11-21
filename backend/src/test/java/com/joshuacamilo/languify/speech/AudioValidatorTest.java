package com.joshuacamilo.languify.speech;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.joshuacamilo.languify.common.error.ApiException;
import java.nio.charset.StandardCharsets;
import java.util.Arrays;
import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockMultipartFile;

/** O validador reconhece formatos pelos bytes e recusa ficheiros disfarçados. */
class AudioValidatorTest {

  private final AudioValidator validator =
      new AudioValidator(new SpeechProperties("mock", 1024, new SpeechProperties.Whisper("x", null, "whisper-1")));

  @Test
  void detectsCommonFormats() {
    assertThat(AudioValidator.detect(bytes("....ftypM4A ....")))
        .isEqualTo(AudioValidator.AudioFormat.M4A);
    assertThat(AudioValidator.detect(bytes("RIFF....WAVEfmt ")))
        .isEqualTo(AudioValidator.AudioFormat.WAV);
    assertThat(AudioValidator.detect(bytes("OggS............")))
        .isEqualTo(AudioValidator.AudioFormat.OGG);
    assertThat(AudioValidator.detect(bytes("ID3.............")))
        .isEqualTo(AudioValidator.AudioFormat.MP3);
  }

  @Test
  void rejectsFilesThatAreNotAudio() {
    MockMultipartFile fake =
        new MockMultipartFile("file", "audio.m4a", "audio/mp4", bytes("<script>alert(1)</script>"));
    assertThatThrownBy(() -> validator.validate(fake)).isInstanceOf(ApiException.class);
  }

  @Test
  void rejectsFilesThatAreTooLarge() {
    byte[] big = Arrays.copyOf(bytes("RIFF....WAVEfmt "), 4096);
    MockMultipartFile file = new MockMultipartFile("file", "a.wav", "audio/wav", big);
    assertThatThrownBy(() -> validator.validate(file))
        .isInstanceOf(ApiException.class)
        .hasMessageContaining("grande");
  }

  @Test
  void renamesFileBasedOnDetectedFormat() {
    MockMultipartFile file =
        new MockMultipartFile("file", "../../etc/passwd.wav", "audio/wav", bytes("RIFF....WAVEfmt "));
    AudioInput input = validator.validate(file);
    assertThat(input.filename()).isEqualTo("audio.wav");
    assertThat(input.contentType()).isEqualTo("audio/wav");
  }

  private static byte[] bytes(String text) {
    return text.getBytes(StandardCharsets.US_ASCII);
  }
}
