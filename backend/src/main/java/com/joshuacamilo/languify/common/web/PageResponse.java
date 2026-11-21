package com.joshuacamilo.languify.common.web;

import java.util.List;
import org.springframework.data.domain.Page;

/**
 * Resposta paginada estável para a API.
 *
 * <p>Não devolvemos o {@code Page} do Spring diretamente porque o JSON dele é enorme e pode mudar
 * entre versões. Este record é o nosso contrato com a app.
 */
public record PageResponse<T>(
    List<T> content, int page, int size, long totalElements, int totalPages) {

  /** Cria a resposta a partir de uma página do Spring Data e do conteúdo já convertido para DTOs. */
  public static <T> PageResponse<T> of(Page<?> page, List<T> content) {
    return new PageResponse<>(
        content, page.getNumber(), page.getSize(), page.getTotalElements(), page.getTotalPages());
  }
}
