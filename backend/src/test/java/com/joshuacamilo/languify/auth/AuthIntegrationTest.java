package com.joshuacamilo.languify.auth;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.joshuacamilo.languify.auth.dto.AuthResponse;
import com.joshuacamilo.languify.support.AbstractIntegrationTest;
import java.util.Map;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MvcResult;

/** Registo, login, refresh com rotação, deteção de reutilização e logout. */
class AuthIntegrationTest extends AbstractIntegrationTest {

  @Test
  void registerReturnsTokensAndProfile() throws Exception {
    AuthResponse auth = register("Joshua", "pt-PT");

    assertThat(auth.accessToken()).isNotBlank();
    assertThat(auth.refreshToken()).isNotBlank();
    assertThat(auth.tokenType()).isEqualTo("Bearer");
    assertThat(auth.user().name()).isEqualTo("Joshua");
    assertThat(auth.user().nativeLanguage().code()).isEqualTo("pt-PT");
    assertThat(auth.user().linkedProviders()).containsExactly("password");
  }

  @Test
  void duplicateEmailIsConflict() throws Exception {
    Map<String, String> body =
        Map.of(
            "name", "Ana",
            "email", "ana-duplicada@test.dev",
            "password", "password123",
            "nativeLanguage", "pt-PT");
    mockMvc
        .perform(post("/api/v1/auth/register").contentType(MediaType.APPLICATION_JSON).content(json(body)))
        .andExpect(status().isCreated());
    mockMvc
        .perform(post("/api/v1/auth/register").contentType(MediaType.APPLICATION_JSON).content(json(body)))
        .andExpect(status().isConflict())
        .andExpect(jsonPath("$.code").value("conflict"));
  }

  @Test
  void weakPasswordIsRejectedWithFieldErrors() throws Exception {
    mockMvc
        .perform(
            post("/api/v1/auth/register")
                .contentType(MediaType.APPLICATION_JSON)
                .content(
                    json(
                        Map.of(
                            "name", "Ana",
                            "email", "fraca@test.dev",
                            "password", "123",
                            "nativeLanguage", "pt-PT"))))
        .andExpect(status().isBadRequest())
        .andExpect(jsonPath("$.code").value("validation_failed"))
        .andExpect(jsonPath("$.errors.password").exists());
  }

  @Test
  void loginWithWrongPasswordIs401() throws Exception {
    AuthResponse auth = register("Carlos", "en-US");
    mockMvc
        .perform(
            post("/api/v1/auth/login")
                .contentType(MediaType.APPLICATION_JSON)
                .content(json(Map.of("email", auth.user().email(), "password", "errada999"))))
        .andExpect(status().isUnauthorized())
        .andExpect(jsonPath("$.code").value("unauthorized"));
  }

  @Test
  void loginWithCorrectPasswordWorks() throws Exception {
    AuthResponse auth = register("Carla", "en-US");
    mockMvc
        .perform(
            post("/api/v1/auth/login")
                .contentType(MediaType.APPLICATION_JSON)
                .content(json(Map.of("email", auth.user().email().toUpperCase(), "password", "password123"))))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.accessToken").isNotEmpty());
  }

  @Test
  void protectedRouteRequiresToken() throws Exception {
    mockMvc
        .perform(get("/api/v1/users/me"))
        .andExpect(status().isUnauthorized())
        .andExpect(jsonPath("$.code").value("unauthorized"));

    AuthResponse auth = register("Henrique", "de-DE");
    mockMvc
        .perform(get("/api/v1/users/me").header(HttpHeaders.AUTHORIZATION, bearer(auth)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.name").value("Henrique"))
        .andExpect(jsonPath("$.passwordHash").doesNotExist());
  }

  @Test
  void refreshRotatesAndReuseRevokesEverything() throws Exception {
    AuthResponse auth = register("Rita", "es-ES");

    // 1.º refresh: funciona e devolve um refresh token NOVO.
    AuthResponse rotated = refresh(auth.refreshToken());
    assertThat(rotated.refreshToken()).isNotEqualTo(auth.refreshToken());

    // Reutilizar o token antigo = sinal de roubo → 401...
    mockMvc
        .perform(
            post("/api/v1/auth/refresh")
                .contentType(MediaType.APPLICATION_JSON)
                .content(json(Map.of("refreshToken", auth.refreshToken()))))
        .andExpect(status().isUnauthorized());

    // ...e todas as sessões são revogadas, incluindo a que acabou de ser emitida.
    mockMvc
        .perform(
            post("/api/v1/auth/refresh")
                .contentType(MediaType.APPLICATION_JSON)
                .content(json(Map.of("refreshToken", rotated.refreshToken()))))
        .andExpect(status().isUnauthorized());
  }

  @Test
  void logoutRevokesRefreshToken() throws Exception {
    AuthResponse auth = register("Marta", "fr-FR");
    mockMvc
        .perform(
            post("/api/v1/auth/logout")
                .contentType(MediaType.APPLICATION_JSON)
                .content(json(Map.of("refreshToken", auth.refreshToken()))))
        .andExpect(status().isNoContent());
    mockMvc
        .perform(
            post("/api/v1/auth/refresh")
                .contentType(MediaType.APPLICATION_JSON)
                .content(json(Map.of("refreshToken", auth.refreshToken()))))
        .andExpect(status().isUnauthorized());
  }

  @Test
  void socialLoginWithoutConfigurationIs503() throws Exception {
    mockMvc
        .perform(
            post("/api/v1/auth/google")
                .contentType(MediaType.APPLICATION_JSON)
                .content(json(Map.of("idToken", "qualquer"))))
        .andExpect(status().isServiceUnavailable())
        .andExpect(jsonPath("$.code").value("social_login_disabled"));
  }

  private AuthResponse refresh(String refreshToken) throws Exception {
    MvcResult result =
        mockMvc
            .perform(
                post("/api/v1/auth/refresh")
                    .contentType(MediaType.APPLICATION_JSON)
                    .content(json(Map.of("refreshToken", refreshToken))))
            .andExpect(status().isOk())
            .andReturn();
    return read(result, AuthResponse.class);
  }
}
