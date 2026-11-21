package com.joshuacamilo.languify.auth.social;

/**
 * A identidade extraída de um ID token do Google/Apple, depois de validado.
 *
 * @param subject id estável da pessoa nesse fornecedor (claim "sub")
 * @param email pode ser um email "privado" de reencaminhamento no caso da Apple
 * @param name pode ser null (a Apple não o envia no token)
 */
public record SocialIdentity(
    SocialProvider provider, String subject, String email, boolean emailVerified, String name) {}
