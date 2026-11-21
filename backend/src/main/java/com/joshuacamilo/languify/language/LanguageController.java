package com.joshuacamilo.languify.language;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import java.util.Arrays;
import java.util.List;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * Lista pública das línguas suportadas.
 *
 * <p>A app usa isto para preencher os seletores de língua (registo, perfil, modo cara-a-cara) sem
 * ter a lista "hardcoded".
 */
@RestController
@RequestMapping("/api/v1/languages")
@Tag(name = "Línguas")
public class LanguageController {

  @GetMapping
  @Operation(summary = "Lista as línguas suportadas")
  public List<LanguageResponse> list() {
    return Arrays.stream(SupportedLanguage.values())
        .map(lang -> new LanguageResponse(lang.code(), lang.displayName()))
        .toList();
  }

  /** Uma língua como a app a vê: código + nome para mostrar. */
  public record LanguageResponse(String code, String name) {}
}
