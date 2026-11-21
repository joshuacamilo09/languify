# 0002 — O Flyway é a única fonte de verdade do esquema

**Estado:** aceite

## Contexto
O projeto antigo usava `ddl-auto=update`: o Hibernate alterava a BD sozinho no arranque. Isso é imprevisível (nunca apaga colunas, pode falhar a meio) e impossível de rever num PR.

## Decisão
- `spring.jpa.hibernate.ddl-auto=none`.
- Todo o esquema vive em `src/main/resources/db/migration/V*.sql`, versionado no git.
- Colunas calculadas (`conversations.location` em PostGIS, `messages.search_vector` para full-text) são `GENERATED ALWAYS AS ... STORED`: a BD mantém-nas e o JPA nem sabe que existem.

## Consequências
- Cada alteração ao esquema é um ficheiro novo e revisível.
- Os testes de integração correm as migrações contra um PostgreSQL real (Testcontainers), por isso um erro de SQL aparece no CI e não em produção.
