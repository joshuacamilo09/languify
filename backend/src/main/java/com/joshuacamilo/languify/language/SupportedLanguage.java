package com.joshuacamilo.languify.language;

import com.fasterxml.jackson.annotation.JsonCreator;
import com.fasterxml.jackson.annotation.JsonValue;
import java.util.Arrays;
import java.util.Locale;
import java.util.Optional;

/**
 * Línguas suportadas pelo Languify.
 *
 * <p>Cada língua sabe como se chama em cada "sistema":
 *
 * <ul>
 *   <li>{@code code}: código BCP-47 usado na nossa API e na BD (ex.: "pt-PT");
 *   <li>{@code isoCode}: código ISO 639-1 de 2 letras (Whisper, LibreTranslate) (ex.: "pt");
 *   <li>{@code deeplTargetCode}: código que o DeepL espera como língua de destino (ex.: "PT-PT").
 * </ul>
 *
 * <p>Substitui o texto livre do projeto antigo ("English (Default)"), que tornava impossível
 * traduzir de forma fiável.
 *
 * <p>No JSON aparece como o código ({@code "pt-PT"}), graças a {@code @JsonValue}/{@code
 * @JsonCreator}.
 */
public enum SupportedLanguage {
  PT_PT("pt-PT", "Português (Portugal)", "pt", "PT-PT"),
  PT_BR("pt-BR", "Português (Brasil)", "pt", "PT-BR"),
  EN_US("en-US", "English (US)", "en", "EN-US"),
  EN_GB("en-GB", "English (UK)", "en", "EN-GB"),
  ES_ES("es-ES", "Español", "es", "ES"),
  FR_FR("fr-FR", "Français", "fr", "FR"),
  DE_DE("de-DE", "Deutsch", "de", "DE"),
  IT_IT("it-IT", "Italiano", "it", "IT"),
  NL_NL("nl-NL", "Nederlands", "nl", "NL"),
  JA_JP("ja-JP", "日本語", "ja", "JA"),
  ZH_CN("zh-CN", "中文（简体）", "zh", "ZH"),
  AR("ar", "العربية", "ar", "AR"),
  RU_RU("ru-RU", "Русский", "ru", "RU");

  private final String code;
  private final String displayName;
  private final String isoCode;
  private final String deeplTargetCode;

  SupportedLanguage(String code, String displayName, String isoCode, String deeplTargetCode) {
    this.code = code;
    this.displayName = displayName;
    this.isoCode = isoCode;
    this.deeplTargetCode = deeplTargetCode;
  }

  /** Converte um código ("pt-PT", "PT-pt"...) numa língua. Lança exceção se não for suportada. */
  @JsonCreator
  public static SupportedLanguage fromCode(String code) {
    if (code == null) {
      throw new IllegalArgumentException("Língua em falta");
    }
    return Arrays.stream(values())
        .filter(lang -> lang.code.equalsIgnoreCase(code.trim()))
        .findFirst()
        .orElseThrow(() -> new IllegalArgumentException("Língua não suportada: " + code));
  }

  /**
   * Encontra a primeira língua com um dado código ISO de 2 letras (ex.: o DeepL deteta "PT" e
   * nós devolvemos PT_PT). Usado para interpretar a língua detetada por fornecedores externos.
   */
  public static Optional<SupportedLanguage> fromIsoCode(String isoCode) {
    if (isoCode == null || isoCode.isBlank()) {
      return Optional.empty();
    }
    String normalized = isoCode.trim().toLowerCase(Locale.ROOT);
    String base = normalized.contains("-") ? normalized.substring(0, normalized.indexOf('-')) : normalized;
    return Arrays.stream(values()).filter(lang -> lang.isoCode.equals(base)).findFirst();
  }

  @JsonValue
  public String code() {
    return code;
  }

  public String displayName() {
    return displayName;
  }

  public String isoCode() {
    return isoCode;
  }

  public String deeplTargetCode() {
    return deeplTargetCode;
  }

  /** O DeepL aceita como origem apenas o código base em maiúsculas ("PT", "EN"). */
  public String deeplSourceCode() {
    return isoCode.toUpperCase(Locale.ROOT);
  }
}
