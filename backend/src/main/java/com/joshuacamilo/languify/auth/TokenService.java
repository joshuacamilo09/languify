package com.joshuacamilo.languify.auth;

import com.joshuacamilo.languify.common.error.ApiException;
import com.joshuacamilo.languify.common.security.JwtConfig;
import com.joshuacamilo.languify.common.security.JwtProperties;
import com.joshuacamilo.languify.user.User;
import com.joshuacamilo.languify.user.dto.UserResponse;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.Clock;
import java.time.Instant;
import java.util.Base64;
import java.util.HexFormat;
import java.util.List;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.security.oauth2.jose.jws.MacAlgorithm;
import org.springframework.security.oauth2.jwt.JwsHeader;
import org.springframework.security.oauth2.jwt.JwtClaimsSet;
import org.springframework.security.oauth2.jwt.JwtEncoder;
import org.springframework.security.oauth2.jwt.JwtEncoderParameters;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Emite e renova tokens.
 *
 * <p><b>Access token</b> (JWT, 15 min): vai em cada pedido. Não é guardado em lado nenhum: o
 * servidor só verifica a assinatura. Por isso é curto, já que não dá para o revogar.
 *
 * <p><b>Refresh token</b> (aleatório, 30 dias): serve só para obter um novo access token. Fica
 * na BD (em hash) e pode ser revogado (logout).
 *
 * <p><b>Rotação com deteção de reutilização</b>: cada refresh devolve um refresh token NOVO e
 * revoga o antigo. Se alguém apresentar um refresh token já revogado, é sinal de que foi
 * roubado (o dono legítimo e o atacante estão a usá-lo os dois). Nesse caso revogamos TODAS as
 * sessões do utilizador, e quem tiver o token roubado fica sem acesso.
 */
@Service
public class TokenService {

  private static final Logger log = LoggerFactory.getLogger(TokenService.class);
  private static final SecureRandom RANDOM = new SecureRandom();

  private final JwtEncoder jwtEncoder;
  private final JwtProperties properties;
  private final RefreshTokenRepository refreshTokens;
  private final Clock clock;

  public TokenService(
      JwtEncoder jwtEncoder,
      JwtProperties properties,
      RefreshTokenRepository refreshTokens,
      Clock clock) {
    this.jwtEncoder = jwtEncoder;
    this.properties = properties;
    this.refreshTokens = refreshTokens;
    this.clock = clock;
  }

  /** Par de tokens devolvido ao cliente. */
  public record TokenPair(
      String accessToken, String refreshToken, long expiresInSeconds, UserResponse user) {}

  /** Emite um par novo (login, registo). Tem de correr dentro de uma transação. */
  public TokenPair issue(User user) {
    return new TokenPair(
        createAccessToken(user),
        createRefreshToken(user),
        properties.accessTokenTtl().toSeconds(),
        // Convertido para DTO aqui, ainda dentro da transação (a entidade pode ser lazy).
        UserResponse.from(user));
  }

  /** Troca um refresh token válido por um par novo (e revoga o antigo). */
  @Transactional(noRollbackFor = ApiException.class)
  public TokenPair rotate(String rawRefreshToken) {
    Instant now = clock.instant();
    RefreshToken stored =
        refreshTokens
            .findByTokenHash(hash(rawRefreshToken))
            .orElseThrow(() -> ApiException.unauthorized("Sessão inválida. Faz login outra vez."));

    if (stored.isRevoked()) {
      // noRollbackFor: esta revogação em massa fica gravada mesmo com a exceção a seguir.
      int revoked = refreshTokens.revokeAllForUser(stored.getUser().getId(), now);
      log.warn(
          "Reutilização de refresh token detetada para o utilizador {}; {} sessões revogadas",
          stored.getUser().getId(),
          revoked);
      throw ApiException.unauthorized("Sessão inválida. Faz login outra vez.");
    }
    if (stored.isExpired(now)) {
      throw ApiException.unauthorized("Sessão expirada. Faz login outra vez.");
    }

    stored.revoke(now);
    return issue(stored.getUser());
  }

  /** Logout: revoga o refresh token (se existir). Idempotente. */
  @Transactional
  public void revoke(String rawRefreshToken) {
    refreshTokens.findByTokenHash(hash(rawRefreshToken)).ifPresent(t -> t.revoke(clock.instant()));
  }

  private String createAccessToken(User user) {
    Instant now = clock.instant();
    JwtClaimsSet claims =
        JwtClaimsSet.builder()
            .issuer(properties.issuer())
            .issuedAt(now)
            .expiresAt(now.plus(properties.accessTokenTtl()))
            .subject(user.getId().toString())
            .claim("name", user.getName())
            .claim(JwtConfig.ROLES_CLAIM, List.of(user.getRole().name()))
            .build();
    JwsHeader header = JwsHeader.with(MacAlgorithm.HS256).build();
    return jwtEncoder.encode(JwtEncoderParameters.from(header, claims)).getTokenValue();
  }

  private String createRefreshToken(User user) {
    byte[] bytes = new byte[32];
    RANDOM.nextBytes(bytes);
    String raw = Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
    Instant now = clock.instant();
    refreshTokens.save(new RefreshToken(user, hash(raw), now, now.plus(properties.refreshTokenTtl())));
    return raw;
  }

  static String hash(String raw) {
    try {
      MessageDigest digest = MessageDigest.getInstance("SHA-256");
      return HexFormat.of().formatHex(digest.digest(raw.getBytes(StandardCharsets.UTF_8)));
    } catch (NoSuchAlgorithmException e) {
      throw new IllegalStateException("SHA-256 não disponível", e);
    }
  }
}
