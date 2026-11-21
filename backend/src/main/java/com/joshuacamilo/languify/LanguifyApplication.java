package com.joshuacamilo.languify;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.ConfigurationPropertiesScan;
import org.springframework.scheduling.annotation.EnableAsync;
import org.springframework.scheduling.annotation.EnableScheduling;

/**
 * Ponto de entrada da aplicação.
 *
 * <ul>
 *   <li>{@code @SpringBootApplication} liga a auto-configuração e procura componentes neste pacote
 *       e em todos os subpacotes (auth, user, conversation, ...).
 *   <li>{@code @ConfigurationPropertiesScan} encontra os records {@code *Properties} que mapeiam o
 *       bloco {@code languify.*} do application.yml.
 *   <li>{@code @EnableScheduling} permite tarefas agendadas (ex.: limpar refresh tokens expirados).
 *   <li>{@code @EnableAsync} permite métodos {@code @Async} (ex.: enviar notificações push sem
 *       atrasar a resposta ao utilizador).
 * </ul>
 */
@SpringBootApplication
@ConfigurationPropertiesScan
@EnableScheduling
@EnableAsync
public class LanguifyApplication {

  public static void main(String[] args) {
    SpringApplication.run(LanguifyApplication.class, args);
  }
}
