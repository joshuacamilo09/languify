package com.joshuacamilo.languify.common.ratelimit;

import com.joshuacamilo.languify.common.security.ProblemDetailSecurityHandlers;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.time.Duration;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.lang.NonNull;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.filter.OncePerRequestFilter;

/**
 * Filtro HTTP que aplica o limite de pedidos a toda a API.
 *
 * <p>Corre DEPOIS do filtro do JWT (ver {@code SecurityConfig}), por isso já sabe quem é o
 * utilizador: utilizadores autenticados são limitados pelo seu id, anónimos pelo IP.
 *
 * <p>Não é um {@code @Component} de propósito: se fosse, o Spring Boot registava-o também como
 * filtro global e corria fora da cadeia de segurança.
 */
public class RateLimitFilter extends OncePerRequestFilter {

  private static final Duration WINDOW = Duration.ofMinutes(1);

  private final RateLimiter rateLimiter;
  private final RateLimitProperties properties;
  private final ProblemDetailSecurityHandlers problemWriter;

  public RateLimitFilter(
      RateLimiter rateLimiter,
      RateLimitProperties properties,
      ProblemDetailSecurityHandlers problemWriter) {
    this.rateLimiter = rateLimiter;
    this.properties = properties;
    this.problemWriter = problemWriter;
  }

  /** Só limitamos a API; health checks, Swagger e o WebSocket ficam de fora. */
  @Override
  protected boolean shouldNotFilter(@NonNull HttpServletRequest request) {
    return !properties.enabled() || !request.getRequestURI().startsWith("/api/");
  }

  @Override
  protected void doFilterInternal(
      @NonNull HttpServletRequest request,
      @NonNull HttpServletResponse response,
      @NonNull FilterChain chain)
      throws ServletException, IOException {

    boolean authRoute = request.getRequestURI().startsWith("/api/v1/auth/");
    String bucket = authRoute ? "auth" : "api";
    int limit = authRoute ? properties.authRequestsPerMinute() : properties.apiRequestsPerMinute();
    String key = authRoute ? "ip:" + request.getRemoteAddr() : clientKey(request);

    RateLimiter.RateLimitResult result = rateLimiter.tryConsume(bucket, key, limit, WINDOW);
    response.setHeader("X-RateLimit-Remaining", String.valueOf(result.remaining()));

    if (!result.allowed()) {
      response.setHeader(HttpHeaders.RETRY_AFTER, String.valueOf(result.retryAfterSeconds()));
      problemWriter.write(
          response,
          HttpStatus.TOO_MANY_REQUESTS,
          "Demasiados pedidos. Tenta novamente daqui a " + result.retryAfterSeconds() + "s.",
          "rate_limited");
      return;
    }
    chain.doFilter(request, response);
  }

  private static String clientKey(HttpServletRequest request) {
    Authentication auth = SecurityContextHolder.getContext().getAuthentication();
    if (auth instanceof JwtAuthenticationToken jwtAuth) {
      return "user:" + jwtAuth.getName();
    }
    return "ip:" + request.getRemoteAddr();
  }
}
