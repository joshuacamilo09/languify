# 0003 — JWT curto + refresh token rotativo com deteção de reutilização

**Estado:** aceite

## Contexto
O projeto antigo tinha um único JWT de 1 hora, com o segredo escrito no código, e sem forma de terminar sessões.

## Decisão
- **Access token**: JWT HS256 de 15 minutos, assinado com um segredo vindo do ambiente (`JWT_SECRET`, validado no arranque: ≥ 256 bits). Validado pelo resource server do Spring Security (Nimbus).
- **Refresh token**: 256 bits aleatórios, guardado na BD apenas como SHA-256, válido 30 dias.
- **Rotação**: cada `/auth/refresh` revoga o token usado e emite um novo.
- **Deteção de reutilização**: se chegar um refresh token já revogado, revogamos todas as sessões do utilizador (`@Transactional(noRollbackFor = ApiException.class)` garante que a revogação fica gravada mesmo com o 401).
- Login social (Google/Apple): validamos o ID token no servidor com as chaves públicas (JWKS), o issuer e a audience.

## Consequências
- Um access token roubado só serve 15 minutos; um refresh token roubado é detetado na primeira utilização dupla.
- O logout é real (revoga na BD).
- Trocar para RS256 (chaves assimétricas) é simples se houver vários serviços a validar tokens.
