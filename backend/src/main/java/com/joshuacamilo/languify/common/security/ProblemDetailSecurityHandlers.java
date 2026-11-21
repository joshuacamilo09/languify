package com.joshuacamilo.languify.common.security;

import com.fasterxml.jackson.databind.ObjectMapper;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ProblemDetail;
import org.springframework.security.web.AuthenticationEntryPoint;
import org.springframework.security.web.access.AccessDeniedHandler;
import org.springframework.stereotype.Component;

/**
 * Respostas de erro de segurança no mesmo formato JSON (ProblemDetail) que o resto da API.
 *
 * <p>Sem isto, um 401/403 gerado pelos filtros do Spring Security viria com corpo vazio, e a app
 * teria de tratar dois formatos de erro diferentes.
 */
@Component
public class ProblemDetailSecurityHandlers {

  private final ObjectMapper objectMapper;

  public ProblemDetailSecurityHandlers(ObjectMapper objectMapper) {
    this.objectMapper = objectMapper;
  }

  /** Pedido sem token, ou com token inválido/expirado → 401. */
  public AuthenticationEntryPoint authenticationEntryPoint() {
    return (request, response, ex) ->
        write(response, HttpStatus.UNAUTHORIZED, "Token em falta, inválido ou expirado", "unauthorized");
  }

  /** Token válido mas sem permissão (ex.: rota de admin) → 403. */
  public AccessDeniedHandler accessDeniedHandler() {
    return (request, response, ex) ->
        write(response, HttpStatus.FORBIDDEN, "Não tens permissão para esta operação", "forbidden");
  }

  public void write(HttpServletResponse response, HttpStatus status, String detail, String code)
      throws IOException {
    ProblemDetail problem = ProblemDetail.forStatusAndDetail(status, detail);
    problem.setTitle(status.getReasonPhrase());
    problem.setProperty("code", code);
    response.setStatus(status.value());
    response.setContentType(MediaType.APPLICATION_PROBLEM_JSON_VALUE);
    objectMapper.writeValue(response.getOutputStream(), problem);
  }
}
