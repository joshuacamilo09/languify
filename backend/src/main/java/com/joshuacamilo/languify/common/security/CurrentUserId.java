package com.joshuacamilo.languify.common.security;

import java.lang.annotation.Documented;
import java.lang.annotation.ElementType;
import java.lang.annotation.Retention;
import java.lang.annotation.RetentionPolicy;
import java.lang.annotation.Target;

/**
 * Marca um parâmetro {@code UUID} de um controller para receber o id do utilizador autenticado.
 *
 * <pre>
 * &#64;GetMapping("/me")
 * public UserResponse me(&#64;CurrentUserId UUID userId) { ... }
 * </pre>
 *
 * <p>É a correção do maior problema de segurança do projeto antigo: os endpoints recebiam o id do
 * utilizador no URL ({@code /profile/{id}}), por isso qualquer pessoa autenticada podia ver ou
 * apagar a conta de outra. Agora o id vem SEMPRE do token assinado.
 */
@Target(ElementType.PARAMETER)
@Retention(RetentionPolicy.RUNTIME)
@Documented
public @interface CurrentUserId {}
