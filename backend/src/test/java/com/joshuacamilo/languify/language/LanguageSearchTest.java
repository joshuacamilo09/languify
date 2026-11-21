package com.joshuacamilo.languify.language;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;

class LanguageSearchTest {

  @Test
  void matchesPortugueseNativeAndCodeNames() {
    assertThat(LanguageSearch.matching("espanhol")).containsExactly(SupportedLanguage.ES_ES);
    assertThat(LanguageSearch.matching("Español")).containsExactly(SupportedLanguage.ES_ES);
    assertThat(LanguageSearch.matching("es")).contains(SupportedLanguage.ES_ES);
  }

  @Test
  void ignoresAccentsAndCase() {
    assertThat(LanguageSearch.matching("JAPONES")).containsExactly(SupportedLanguage.JA_JP);
    assertThat(LanguageSearch.matching("alemao")).containsExactly(SupportedLanguage.DE_DE);
  }

  @Test
  void tooShortOrUnknownMatchesNothing() {
    assertThat(LanguageSearch.matching("e")).isEmpty();
    assertThat(LanguageSearch.matching("klingon")).isEmpty();
    assertThat(LanguageSearch.matching(null)).isEmpty();
  }
}
