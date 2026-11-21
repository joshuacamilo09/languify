package com.joshuacamilo.languify.translation;

import com.joshuacamilo.languify.language.SupportedLanguage;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * Tradução avulsa, fora de uma conversa (ex.: traduzir uma placa ou um menu rapidamente).
 * Protegida pelo rate limiter global.
 */
@RestController
@RequestMapping("/api/v1/translate")
@Tag(name = "Tradução")
public class TranslationController {

  private final TranslationService translationService;

  public TranslationController(TranslationService translationService) {
    this.translationService = translationService;
  }

  @PostMapping
  @Operation(summary = "Traduz um texto")
  public TranslateResponse translate(@Valid @RequestBody TranslateRequest request) {
    TranslationOutcome outcome =
        translationService.translate(
            TranslationRequest.simple(request.text().strip(), request.source(), request.target()));
    return new TranslateResponse(
        outcome.translatedText(), outcome.detectedSource(), outcome.provider(), outcome.latencyMs());
  }

  /** {@code source} é opcional (null = detetar). */
  public record TranslateRequest(
      @NotBlank @Size(max = 2000) String text,
      SupportedLanguage source,
      @NotNull SupportedLanguage target) {}

  public record TranslateResponse(
      String translatedText, SupportedLanguage detectedSource, String provider, int latencyMs) {}
}
