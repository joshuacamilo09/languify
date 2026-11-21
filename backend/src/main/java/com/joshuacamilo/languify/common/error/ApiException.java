package com.joshuacamilo.languify.common.error;

import org.springframework.http.HttpStatus;

/**
 * Exceção de negócio da API.
 *
 * <p>Qualquer serviço pode lançar uma destas e o {@link GlobalExceptionHandler} transforma-a numa
 * resposta HTTP com o status certo e um corpo ProblemDetail (RFC 9457), por exemplo:
 *
 * <pre>
 * { "status": 404, "title": "Not Found", "detail": "Conversa não encontrada", "code": "not_found" }
 * </pre>
 *
 * <p>Usa-se pelos métodos de fábrica: {@code throw ApiException.notFound("Conversa não encontrada")}.
 * O campo {@code code} é estável e serve para a app reagir a erros específicos.
 */
public class ApiException extends RuntimeException {

  private final HttpStatus status;
  private final String code;
  private final Long retryAfterSeconds;

  public ApiException(HttpStatus status, String code, String message) {
    this(status, code, message, null);
  }

  private ApiException(HttpStatus status, String code, String message, Long retryAfterSeconds) {
    super(message);
    this.status = status;
    this.code = code;
    this.retryAfterSeconds = retryAfterSeconds;
  }

  public static ApiException badRequest(String message) {
    return new ApiException(HttpStatus.BAD_REQUEST, "bad_request", message);
  }

  public static ApiException unauthorized(String message) {
    return new ApiException(HttpStatus.UNAUTHORIZED, "unauthorized", message);
  }

  public static ApiException forbidden(String message) {
    return new ApiException(HttpStatus.FORBIDDEN, "forbidden", message);
  }

  /** Também usado quando o recurso existe mas o utilizador não lhe tem acesso (não revelamos que existe). */
  public static ApiException notFound(String message) {
    return new ApiException(HttpStatus.NOT_FOUND, "not_found", message);
  }

  public static ApiException conflict(String message) {
    return new ApiException(HttpStatus.CONFLICT, "conflict", message);
  }

  public static ApiException unprocessable(String message) {
    return new ApiException(HttpStatus.UNPROCESSABLE_ENTITY, "unprocessable", message);
  }

  public static ApiException payloadTooLarge(String message) {
    return new ApiException(HttpStatus.PAYLOAD_TOO_LARGE, "payload_too_large", message);
  }

  public static ApiException tooManyRequests(String message, long retryAfterSeconds) {
    return new ApiException(
        HttpStatus.TOO_MANY_REQUESTS, "rate_limited", message, retryAfterSeconds);
  }

  public static ApiException serviceUnavailable(String code, String message) {
    return new ApiException(HttpStatus.SERVICE_UNAVAILABLE, code, message);
  }

  public HttpStatus getStatus() {
    return status;
  }

  public String getCode() {
    return code;
  }

  public Long getRetryAfterSeconds() {
    return retryAfterSeconds;
  }
}
