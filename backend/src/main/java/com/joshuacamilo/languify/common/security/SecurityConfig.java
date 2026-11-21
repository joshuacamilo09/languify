package com.joshuacamilo.languify.common.security;

import com.joshuacamilo.languify.common.ratelimit.RateLimitFilter;
import com.joshuacamilo.languify.common.ratelimit.RateLimitProperties;
import com.joshuacamilo.languify.common.ratelimit.RateLimiter;
import java.util.List;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.config.annotation.method.configuration.EnableMethodSecurity;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.crypto.factory.PasswordEncoderFactories;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationConverter;
import org.springframework.security.oauth2.server.resource.web.authentication.BearerTokenAuthenticationFilter;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;

/**
 * Regras de segurança HTTP.
 *
 * <p>Resumo:
 *
 * <ul>
 *   <li>API stateless: sem sessões nem cookies, cada pedido traz um JWT no header {@code
 *       Authorization: Bearer ...}. Por isso o CSRF não se aplica e está desligado.
 *   <li>Rotas públicas: autenticação, lista de línguas, health, Swagger e o handshake do WebSocket
 *       (o WebSocket valida o token no frame CONNECT, ver {@code StompAuthChannelInterceptor}).
 *   <li>/api/v1/admin/** só para ADMIN. Tudo o resto exige um token válido.
 *   <li>A seguir ao filtro do JWT corre o rate limiter.
 * </ul>
 */
@Configuration
@EnableWebSecurity
@EnableMethodSecurity
public class SecurityConfig {

  @Bean
  public SecurityFilterChain securityFilterChain(
      HttpSecurity http,
      JwtAuthenticationConverter jwtAuthenticationConverter,
      CorsConfigurationSource corsConfigurationSource,
      ProblemDetailSecurityHandlers problemHandlers,
      RateLimiter rateLimiter,
      RateLimitProperties rateLimitProperties)
      throws Exception {

    http.csrf(AbstractHttpConfigurer::disable)
        .cors(cors -> cors.configurationSource(corsConfigurationSource))
        .sessionManagement(s -> s.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
        .authorizeHttpRequests(
            auth ->
                auth.requestMatchers("/api/v1/auth/**", "/api/v1/languages")
                    .permitAll()
                    .requestMatchers("/ws", "/ws/**")
                    .permitAll()
                    .requestMatchers(
                        "/actuator/health/**", "/actuator/info", "/actuator/prometheus")
                    .permitAll()
                    .requestMatchers("/v3/api-docs/**", "/swagger-ui/**", "/swagger-ui.html")
                    .permitAll()
                    .requestMatchers("/error")
                    .permitAll()
                    .requestMatchers("/api/v1/admin/**")
                    .hasRole("ADMIN")
                    .anyRequest()
                    .authenticated())
        // "Resource server" = esta API valida JWT em cada pedido.
        .oauth2ResourceServer(
            oauth ->
                oauth
                    .authenticationEntryPoint(problemHandlers.authenticationEntryPoint())
                    .jwt(jwt -> jwt.jwtAuthenticationConverter(jwtAuthenticationConverter)))
        .exceptionHandling(
            ex ->
                ex.authenticationEntryPoint(problemHandlers.authenticationEntryPoint())
                    .accessDeniedHandler(problemHandlers.accessDeniedHandler()))
        .addFilterAfter(
            new RateLimitFilter(rateLimiter, rateLimitProperties, problemHandlers),
            BearerTokenAuthenticationFilter.class);

    return http.build();
  }

  /** BCrypt por defeito, com prefixo {bcrypt} no hash (permite migrar de algoritmo no futuro). */
  @Bean
  public PasswordEncoder passwordEncoder() {
    return PasswordEncoderFactories.createDelegatingPasswordEncoder();
  }

  @Bean
  public CorsConfigurationSource corsConfigurationSource(CorsProperties corsProperties) {
    CorsConfiguration config = new CorsConfiguration();
    config.setAllowedOriginPatterns(corsProperties.allowedOriginPatterns());
    config.setAllowedMethods(List.of("GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"));
    config.setAllowedHeaders(List.of("*"));
    config.setExposedHeaders(List.of("X-Request-Id", "Retry-After", "X-RateLimit-Remaining"));
    // Tokens vão no header, não em cookies → não precisamos de credenciais CORS.
    config.setAllowCredentials(false);

    UrlBasedCorsConfigurationSource source = new UrlBasedCorsConfigurationSource();
    source.registerCorsConfiguration("/**", config);
    return source;
  }
}
