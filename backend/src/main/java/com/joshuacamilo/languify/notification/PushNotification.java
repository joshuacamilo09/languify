package com.joshuacamilo.languify.notification;

import java.util.Map;

/**
 * Uma notificação push.
 *
 * @param data dados extra para a app (ex.: conversationId, para abrir a conversa ao tocar)
 */
public record PushNotification(String title, String body, Map<String, String> data) {}
