package com.joshuacamilo.languify.language;

import jakarta.persistence.AttributeConverter;
import jakarta.persistence.Converter;

/**
 * Ensina o JPA a guardar {@link SupportedLanguage} na BD como o código ("pt-PT") em vez do nome
 * do enum ("PT_PT").
 *
 * <p>{@code autoApply = true}: aplica-se automaticamente a todos os campos deste tipo nas
 * entidades, sem precisar de {@code @Convert} em cada um.
 */
@Converter(autoApply = true)
public class SupportedLanguageConverter implements AttributeConverter<SupportedLanguage, String> {

  @Override
  public String convertToDatabaseColumn(SupportedLanguage language) {
    return language == null ? null : language.code();
  }

  @Override
  public SupportedLanguage convertToEntityAttribute(String code) {
    return code == null ? null : SupportedLanguage.fromCode(code);
  }
}
