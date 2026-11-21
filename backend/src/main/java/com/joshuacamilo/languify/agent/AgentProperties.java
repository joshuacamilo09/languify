package com.joshuacamilo.languify.agent;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

/**
 * Configuração do agente contextual (bloco {@code languify.agent}).
 *
 * @param enabled liga/desliga tudo o que usa o modelo de linguagem (desligado por defeito: custa
 *     dinheiro e precisa de chave)
 * @param contextMessages quantas mensagens anteriores enviar como contexto
 * @param maxRequestsPerHour limite por utilizador de pedidos ao agente (controla a fatura)
 */
@ConfigurationProperties(prefix = "languify.agent")
public record AgentProperties(
    @DefaultValue("false") boolean enabled,
    @DefaultValue("10") int contextMessages,
    @DefaultValue("30") int maxRequestsPerHour) {}
