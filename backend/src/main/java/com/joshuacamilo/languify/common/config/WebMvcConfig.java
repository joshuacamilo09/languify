package com.joshuacamilo.languify.common.config;

import com.joshuacamilo.languify.common.security.CurrentUserIdArgumentResolver;
import java.util.List;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.method.support.HandlerMethodArgumentResolver;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

/**
 * Configuração do Spring MVC.
 *
 * <p>Regista o resolver que injeta o id do utilizador autenticado nos controllers sempre que um
 * parâmetro tem {@code @CurrentUserId}.
 */
@Configuration
public class WebMvcConfig implements WebMvcConfigurer {

  @Override
  public void addArgumentResolvers(List<HandlerMethodArgumentResolver> resolvers) {
    resolvers.add(new CurrentUserIdArgumentResolver());
  }
}
