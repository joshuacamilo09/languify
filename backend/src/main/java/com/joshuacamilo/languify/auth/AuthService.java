package com.joshuacamilo.languify.auth;

import com.joshuacamilo.languify.auth.dto.AuthResponse;
import com.joshuacamilo.languify.auth.dto.LoginRequest;
import com.joshuacamilo.languify.auth.dto.RegisterRequest;
import com.joshuacamilo.languify.auth.dto.SocialLoginRequest;
import com.joshuacamilo.languify.auth.social.SocialIdentity;
import com.joshuacamilo.languify.auth.social.SocialProvider;
import com.joshuacamilo.languify.auth.social.SocialTokenVerifier;
import com.joshuacamilo.languify.common.error.ApiException;
import com.joshuacamilo.languify.language.SupportedLanguage;
import com.joshuacamilo.languify.user.User;
import com.joshuacamilo.languify.user.UserRepository;
import java.util.Optional;
import java.util.UUID;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Registo, login (email/password, Google, Apple), refresh e logout.
 *
 * <p>Correções em relação ao projeto antigo:
 *
 * <ul>
 *   <li>Email duplicado → 409 Conflict (antes rebentava com erro 500).
 *   <li>Login errado → 401 com mensagem genérica. Nunca dizemos se o email existe, para não
 *       ajudar quem anda a testar emails.
 *   <li>Quem entra com Google/Apple não tem password e já não rebenta o registo (a coluna era NOT
 *       NULL).
 *   <li>Login social com um email que já existe liga a conta em vez de criar uma duplicada, mas só
 *       se o fornecedor confirmar que o email foi verificado.
 * </ul>
 */
@Service
public class AuthService {

  private final UserRepository users;
  private final PasswordEncoder passwordEncoder;
  private final TokenService tokenService;
  private final SocialTokenVerifier socialTokenVerifier;
  /** Hash de uma password aleatória, para comparar quando o email não existe (ver {@link #login}). */
  private final String dummyHash;

  public AuthService(
      UserRepository users,
      PasswordEncoder passwordEncoder,
      TokenService tokenService,
      SocialTokenVerifier socialTokenVerifier) {
    this.users = users;
    this.passwordEncoder = passwordEncoder;
    this.tokenService = tokenService;
    this.socialTokenVerifier = socialTokenVerifier;
    this.dummyHash = passwordEncoder.encode(UUID.randomUUID().toString());
  }

  @Transactional
  public AuthResponse register(RegisterRequest request) {
    if (users.existsByEmailIgnoreCase(request.email().trim())) {
      throw ApiException.conflict("Já existe uma conta com este email");
    }
    User user = new User(request.name().strip(), request.email(), request.nativeLanguage());
    user.setPasswordHash(passwordEncoder.encode(request.password()));
    users.save(user);
    return toResponse(tokenService.issue(user));
  }

  @Transactional
  public AuthResponse login(LoginRequest request) {
    Optional<User> user = users.findByEmailIgnoreCase(request.email().trim());

    // Comparamos SEMPRE uma password (mesmo que o email não exista). Assim o tempo de resposta é
    // igual nos dois casos e não dá para descobrir que emails estão registados pelo tempo.
    String hash = user.map(User::getPasswordHash).orElse(null);
    boolean matches = passwordEncoder.matches(request.password(), hash != null ? hash : dummyHash);

    if (user.isEmpty() || !user.get().hasPassword() || !matches) {
      throw ApiException.unauthorized("Email ou password incorretos");
    }
    return toResponse(tokenService.issue(user.get()));
  }

  /** Sem {@code @Transactional} aqui: o {@link TokenService#rotate} gere a sua própria transação. */
  public AuthResponse refresh(String refreshToken) {
    return toResponse(tokenService.rotate(refreshToken));
  }

  public void logout(String refreshToken) {
    tokenService.revoke(refreshToken);
  }

  /** Login com Google ou Apple: encontra a conta, liga-a ou cria uma nova. */
  @Transactional
  public AuthResponse socialLogin(SocialProvider provider, SocialLoginRequest request) {
    SocialIdentity identity = socialTokenVerifier.verify(provider, request.idToken());

    Optional<User> bySubject =
        provider == SocialProvider.GOOGLE
            ? users.findByGoogleSubject(identity.subject())
            : users.findByAppleSubject(identity.subject());

    User user =
        bySubject.orElseGet(
            () ->
                users
                    .findByEmailIgnoreCase(identity.email())
                    .map(existing -> linkAccount(existing, identity))
                    .orElseGet(() -> createSocialUser(identity, request)));
    return toResponse(tokenService.issue(user));
  }

  private User linkAccount(User existing, SocialIdentity identity) {
    if (!identity.emailVerified()) {
      throw ApiException.conflict(
          "Já existe uma conta com este email. Entra com a password para a ligares.");
    }
    setSubject(existing, identity);
    return existing;
  }

  private User createSocialUser(SocialIdentity identity, SocialLoginRequest request) {
    String name = firstNonBlank(identity.name(), request.name(), identity.email().split("@")[0]);
    SupportedLanguage language =
        request.nativeLanguage() != null ? request.nativeLanguage() : SupportedLanguage.EN_US;
    User user = new User(truncate(name), identity.email(), language);
    setSubject(user, identity);
    return users.save(user);
  }

  private static void setSubject(User user, SocialIdentity identity) {
    if (identity.provider() == SocialProvider.GOOGLE) {
      user.setGoogleSubject(identity.subject());
    } else {
      user.setAppleSubject(identity.subject());
    }
  }

  private static String firstNonBlank(String... values) {
    for (String value : values) {
      if (value != null && !value.isBlank()) {
        return value.strip();
      }
    }
    return "Utilizador";
  }

  private static String truncate(String name) {
    return name.length() <= 80 ? name : name.substring(0, 80);
  }

  private static AuthResponse toResponse(TokenService.TokenPair pair) {
    return new AuthResponse(
        pair.accessToken(), pair.refreshToken(), "Bearer", pair.expiresInSeconds(), pair.user());
  }
}
