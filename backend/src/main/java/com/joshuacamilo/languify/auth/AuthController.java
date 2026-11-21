package com.joshuacamilo.languify.auth;

import com.joshuacamilo.languify.auth.dto.AuthResponse;
import com.joshuacamilo.languify.auth.dto.LoginRequest;
import com.joshuacamilo.languify.auth.dto.RefreshRequest;
import com.joshuacamilo.languify.auth.dto.RegisterRequest;
import com.joshuacamilo.languify.auth.dto.SocialLoginRequest;
import com.joshuacamilo.languify.auth.social.SocialProvider;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirements;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** Autenticação. Rotas públicas (não precisam de token), mas com rate limit apertado por IP. */
@RestController
@RequestMapping("/api/v1/auth")
@Tag(name = "Autenticação")
@SecurityRequirements // remove o cadeado do Swagger nestas rotas
public class AuthController {

  private final AuthService authService;

  public AuthController(AuthService authService) {
    this.authService = authService;
  }

  @PostMapping("/register")
  @ResponseStatus(HttpStatus.CREATED)
  @Operation(summary = "Cria uma conta com email e password")
  public AuthResponse register(@Valid @RequestBody RegisterRequest request) {
    return authService.register(request);
  }

  @PostMapping("/login")
  @Operation(summary = "Login com email e password")
  public AuthResponse login(@Valid @RequestBody LoginRequest request) {
    return authService.login(request);
  }

  @PostMapping("/refresh")
  @Operation(summary = "Troca um refresh token por um par de tokens novo")
  public AuthResponse refresh(@Valid @RequestBody RefreshRequest request) {
    return authService.refresh(request.refreshToken());
  }

  @PostMapping("/logout")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @Operation(summary = "Termina a sessão (revoga o refresh token)")
  public void logout(@Valid @RequestBody RefreshRequest request) {
    authService.logout(request.refreshToken());
  }

  @PostMapping("/google")
  @Operation(summary = "Login com Google (envia o ID token do SDK do Google)")
  public AuthResponse google(@Valid @RequestBody SocialLoginRequest request) {
    return authService.socialLogin(SocialProvider.GOOGLE, request);
  }

  @PostMapping("/apple")
  @Operation(summary = "Login com Apple (envia o identity token do Sign in with Apple)")
  public AuthResponse apple(@Valid @RequestBody SocialLoginRequest request) {
    return authService.socialLogin(SocialProvider.APPLE, request);
  }
}
