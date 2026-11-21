package com.joshuacamilo.languify.common.config;

import com.joshuacamilo.languify.common.security.CurrentUserId;
import io.swagger.v3.oas.annotations.OpenAPIDefinition;
import io.swagger.v3.oas.annotations.enums.SecuritySchemeType;
import io.swagger.v3.oas.annotations.info.Info;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.security.SecurityScheme;
import org.springdoc.core.utils.SpringDocUtils;
import org.springframework.context.annotation.Configuration;

/**
 * Configuração da documentação OpenAPI (Swagger).
 *
 * <p>Com a app a correr: http://localhost:8080/swagger-ui.html
 *
 * <p>O botão "Authorize" do Swagger aceita o access token (sem o prefixo "Bearer").
 */
@Configuration
@OpenAPIDefinition(
    info =
        @Info(
            title = "Languify API",
            version = "v1",
            description =
                "Conversação e tradução por voz em tempo real. REST em /api/v1, tempo real em /ws"
                    + " (STOMP)."),
    security = @SecurityRequirement(name = "bearerAuth"))
@SecurityScheme(
    name = "bearerAuth",
    type = SecuritySchemeType.HTTP,
    scheme = "bearer",
    bearerFormat = "JWT")
public class OpenApiConfig {

  static {
    // O parâmetro @CurrentUserId é preenchido pelo servidor a partir do token,
    // por isso não deve aparecer no Swagger como se fosse um parâmetro do pedido.
    SpringDocUtils.getConfig().addAnnotationsToIgnore(CurrentUserId.class);
  }
}
