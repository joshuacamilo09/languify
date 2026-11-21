package com.joshuacamilo.languify.translation;

/**
 * Contrato de um fornecedor de tradução (padrão Strategy).
 *
 * <p>Cada implementação (DeepL, LibreTranslate, LLM, Mock) sabe falar com um serviço. O {@link
 * TranslationService} escolhe qual usar, por ordem de preferência definida na configuração, e
 * passa ao seguinte quando um falha.
 *
 * <p>Para acrescentar um fornecedor novo (ex.: Google Translate) basta criar uma classe
 * {@code @Component} que implemente esta interface e pôr o nome na lista {@code
 * languify.translation.providers}. Não é preciso mexer em mais nada.
 */
public interface TranslationProvider {

  /** Nome usado na configuração e nas métricas (ex.: "deepl"). */
  String name();

  /** Se está configurado (tem chave/URL). Fornecedores indisponíveis são saltados. */
  boolean isAvailable();

  /** Se este fornecedor quer tratar este pedido em particular (por defeito, sim). */
  default boolean supports(TranslationRequest request) {
    return true;
  }

  /** Traduz. Pode lançar exceção: o serviço trata do retry e do fallback. */
  TranslationResult translate(TranslationRequest request);
}
