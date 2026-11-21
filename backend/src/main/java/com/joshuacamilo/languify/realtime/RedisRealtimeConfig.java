package com.joshuacamilo.languify.realtime;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.data.redis.connection.RedisConnectionFactory;
import org.springframework.data.redis.listener.ChannelTopic;
import org.springframework.data.redis.listener.RedisMessageListenerContainer;

/** Subscreve o canal Redis de tempo real e liga-o ao {@link RedisRealtimeRelay}. */
@Configuration
public class RedisRealtimeConfig {

  @Bean
  public RedisMessageListenerContainer realtimeListenerContainer(
      RedisConnectionFactory connectionFactory, RedisRealtimeRelay relay) {
    RedisMessageListenerContainer container = new RedisMessageListenerContainer();
    container.setConnectionFactory(connectionFactory);
    container.addMessageListener(relay, new ChannelTopic(RealtimePublisher.CHANNEL));
    return container;
  }
}
