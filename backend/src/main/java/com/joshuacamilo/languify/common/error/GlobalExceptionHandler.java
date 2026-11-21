package com.joshuacamilo.languify.common.error;

import java.util.LinkedHashMap;
import java.util.Map;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.HttpStatusCode;
import org.springframework.http.ProblemDetail;
import org.springframework.http.ResponseEntity;
import org.springframework.lang.NonNull;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.core.AuthenticationException;
import org.springframework.validation.FieldError;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.context.request.WebRequest;
import org.springframework.web.servlet.mvc.method.annotation.ResponseEntityExceptionHandler;

/**
 * Tradutor central de exceções → respostas HTTP.
 *
 * <p>Estende {@link ResponseEntityExceptionHandler}, que já trata as exceções do próprio Spring MVC
 * (JSON inválido, parâmetro em falta, método não suportado, upload grande demais...) no formato
 * ProblemDetail. Aqui juntamos as nossas: {@link ApiException}, erros de validação com detalhe por
 * campo, segurança e um "apanha-tudo" para erros inesperados (500) que nunca expõe detalhes
 * internos ao cliente.
 */
@RestControllerAdvice
public class GlobalExceptionHandler extends ResponseEntityExceptionHandler {

  private static final Logger log = LoggerFactory.getLogger(GlobalExceptionHandler.class);

  /** Erros de negócio lançados pelos nossos serviços. */
  @ExceptionHandler(ApiException.class)
  public ResponseEntity<ProblemDetail> handleApiException(ApiException ex) {
    ProblemDetail problem = problem(ex.getStatus(), ex.getMessage(), ex.getCode());
    HttpHeaders headers = new HttpHeaders();
    if (ex.getRetryAfterSeconds() != null) {
      headers.set(HttpHeaders.RETRY_AFTER, String.valueOf(ex.getRetryAfterSeconds()));
    }
    return ResponseEntity.status(ex.getStatus()).headers(headers).body(problem);
  }

  /** Falhou um @PreAuthorize (ex.: rota de admin chamada por um utilizador normal). */
  @ExceptionHandler(AccessDeniedException.class)
  public ResponseEntity<ProblemDetail> handleAccessDenied(AccessDeniedException ex) {
    return ResponseEntity.status(HttpStatus.FORBIDDEN)
        .body(problem(HttpStatus.FORBIDDEN, "Não tens permissão para esta operação", "forbidden"));
  }

  @ExceptionHandler(AuthenticationException.class)
  public ResponseEntity<ProblemDetail> handleAuthentication(AuthenticationException ex) {
    return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
        .body(problem(HttpStatus.UNAUTHORIZED, "Autenticação necessária", "unauthorized"));
  }

  /** Violação de uma restrição da BD (ex.: email duplicado numa corrida entre dois pedidos). */
  @ExceptionHandler(DataIntegrityViolationException.class)
  public ResponseEntity<ProblemDetail> handleDataIntegrity(DataIntegrityViolationException ex) {
    log.warn("Violação de integridade: {}", ex.getMostSpecificCause().getMessage());
    return ResponseEntity.status(HttpStatus.CONFLICT)
        .body(problem(HttpStatus.CONFLICT, "O recurso entra em conflito com dados existentes", "conflict"));
  }

  /** Último recurso: regista o erro completo no log, mas devolve uma mensagem genérica. */
  @ExceptionHandler(Exception.class)
  public ResponseEntity<ProblemDetail> handleUnexpected(Exception ex) {
    log.error("Erro inesperado", ex);
    return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR)
        .body(
            problem(
                HttpStatus.INTERNAL_SERVER_ERROR,
                "Ocorreu um erro inesperado. Tenta novamente.",
                "internal_error"));
  }

  /**
   * Erros de {@code @Valid} num corpo JSON. Devolve um mapa campo → mensagem, ex.: {@code
   * "errors": { "email": "must be a well-formed email address" }}.
   */
  @Override
  protected ResponseEntity<Object> handleMethodArgumentNotValid(
      @NonNull MethodArgumentNotValidException ex,
      @NonNull HttpHeaders headers,
      @NonNull HttpStatusCode status,
      @NonNull WebRequest request) {
    Map<String, String> errors = new LinkedHashMap<>();
    for (FieldError fieldError : ex.getBindingResult().getFieldErrors()) {
      errors.putIfAbsent(fieldError.getField(), fieldError.getDefaultMessage());
    }
    ProblemDetail problem =
        problem(HttpStatus.BAD_REQUEST, "Alguns campos são inválidos", "validation_failed");
    problem.setProperty("errors", errors);
    return ResponseEntity.badRequest().body(problem);
  }

  private static ProblemDetail problem(HttpStatusCode status, String detail, String code) {
    ProblemDetail problem = ProblemDetail.forStatusAndDetail(status, detail);
    HttpStatus resolved = HttpStatus.resolve(status.value());
    problem.setTitle(resolved != null ? resolved.getReasonPhrase() : "Error");
    problem.setProperty("code", code);
    return problem;
  }
}
