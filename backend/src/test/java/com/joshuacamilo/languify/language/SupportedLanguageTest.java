package com.joshuacamilo.languify.language;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;

class SupportedLanguageTest {

  @Test
  void parsesCodesIgnoringCase() {
    assertThat(SupportedLanguage.fromCode("pt-PT")).isEqualTo(SupportedLanguage.PT_PT);
    assertThat(SupportedLanguage.fromCode("EN-us")).isEqualTo(SupportedLanguage.EN_US);
  }

  @Test
  void rejectsUnknownCodes() {
    assertThatThrownBy(() -> SupportedLanguage.fromCode("xx-XX"))
        .isInstanceOf(IllegalArgumentException.class);
  }

  @Test
  void mapsIsoCodesFromProviders() {
    assertThat(SupportedLanguage.fromIsoCode("PT")).contains(SupportedLanguage.PT_PT);
    assertThat(SupportedLanguage.fromIsoCode("en-GB")).contains(SupportedLanguage.EN_US);
    assertThat(SupportedLanguage.fromIsoCode("tlh")).isEmpty();
  }

  @Test
  void serializesAsCodeInJson() throws Exception {
    ObjectMapper mapper = new ObjectMapper();
    assertThat(mapper.writeValueAsString(SupportedLanguage.DE_DE)).isEqualTo("\"de-DE\"");
    assertThat(mapper.readValue("\"fr-FR\"", SupportedLanguage.class)).isEqualTo(SupportedLanguage.FR_FR);
  }
}
