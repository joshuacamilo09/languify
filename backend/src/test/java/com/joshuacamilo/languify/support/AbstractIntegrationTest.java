package com.joshuacamilo.languify.support;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.joshuacamilo.languify.auth.dto.AuthResponse;
import java.util.Map;
import java.util.UUID;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.testcontainers.service.connection.ServiceConnection;
import org.springframework.http.MediaType;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;
import org.testcontainers.containers.GenericContainer;
import org.testcontainers.containers.PostgreSQLContainer;
import org.testcontainers.junit.jupiter.Testcontainers;
import org.testcontainers.utility.DockerImageName;

/**
 * Base de todos os testes de integração.
 *
 * <p>Arranca um PostgreSQL com PostGIS e um Redis REAIS em Docker (Testcontainers), uma única vez
 * para todos os testes (padrão "singleton containers"). O {@code @ServiceConnection} liga
 * automaticamente a app a esses containers, sem configurar URLs.
 *
 * <p>Porquê containers reais e não H2/mocks? Usamos PostGIS, pesquisa full-text, {@code DISTINCT
 * ON} e Redis pub/sub. Nada disso existe no H2. Testar contra a BD real apanha erros que só
 * apareceriam em produção.
 *
 * <p>Requer Docker a correr. Sem Docker, estes testes são saltados (não falham).
 */
@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
@Testcontainers(disabledWithoutDocker = true)
public abstract class AbstractIntegrationTest {

  @ServiceConnection
  static final PostgreSQLContainer<?> POSTGRES =
      new PostgreSQLContainer<>(
          DockerImageName.parse("postgis/postgis:16-3.4").asCompatibleSubstituteFor("postgres"));

  @ServiceConnection(name = "redis")
  static final GenericContainer<?> REDIS =
      new GenericContainer<>(DockerImageName.parse("redis:7.4-alpine")).withExposedPorts(6379);

  static {
    POSTGRES.start();
    REDIS.start();
  }

  @Autowired protected MockMvc mockMvc;
  @Autowired protected ObjectMapper objectMapper;

  /** Regista um utilizador novo (email único) e devolve os tokens. */
  protected AuthResponse register(String name, String language) throws Exception {
    String email = name.toLowerCase().replace(" ", "") + "-" + UUID.randomUUID() + "@test.dev";
    MvcResult result =
        mockMvc
            .perform(
                post("/api/v1/auth/register")
                    .contentType(MediaType.APPLICATION_JSON)
                    .content(
                        json(
                            Map.of(
                                "name", name,
                                "email", email,
                                "password", "password123",
                                "nativeLanguage", language))))
            .andExpect(status().isCreated())
            .andReturn();
    return read(result, AuthResponse.class);
  }

  protected static String bearer(AuthResponse auth) {
    return "Bearer " + auth.accessToken();
  }

  protected String json(Object value) throws Exception {
    return objectMapper.writeValueAsString(value);
  }

  protected <T> T read(MvcResult result, Class<T> type) throws Exception {
    return objectMapper.readValue(result.getResponse().getContentAsByteArray(), type);
  }
}
