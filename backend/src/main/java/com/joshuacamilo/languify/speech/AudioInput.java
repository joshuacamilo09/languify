package com.joshuacamilo.languify.speech;

/**
 * Áudio já validado, pronto a enviar para o STT.
 *
 * @param filename nome "limpo" gerado por nós (nunca o nome que veio do cliente)
 * @param contentType tipo MIME detetado pelos bytes do ficheiro
 */
public record AudioInput(byte[] bytes, String filename, String contentType) {}
