package com.joshuacamilo.languify.realtime;

import java.time.Duration;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

/**
 * Configuração do tempo real.
 *
 * @param presenceTtl quanto tempo um utilizador continua "online" sem dar sinal. A app envia um
 *     ping a cada 30 s; se a app morrer sem fechar a ligação, ao fim deste tempo fica offline.
 */
@ConfigurationProperties(prefix = "languify.realtime")
public record RealtimeProperties(@DefaultValue("90s") Duration presenceTtl) {}
