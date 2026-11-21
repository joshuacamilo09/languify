# 0007 — Código explícito, sem Lombok

**Estado:** aceite

## Contexto
O projeto antigo usava `@Data` do Lombok nas entidades JPA. Isso gera `equals`/`hashCode`/`toString` com todas as relações, o que dá loops infinitos e queries escondidas com relações LAZY.

## Decisão
Sem Lombok. DTOs e configurações são **records** Java (imutáveis, sem boilerplate). As entidades têm construtores e getters/setters escritos à mão, apenas os necessários.

## Consequências
- Mais linhas nas entidades, mas zero "magia": o que está no ficheiro é o que corre.
- Cada linha é explicável numa entrevista.
- Menos uma dependência e um annotation processor no build.
