package com.joshuacamilo.languify.user;

import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

/**
 * Acesso à tabela {@code users}.
 *
 * <p>O Spring Data gera a implementação a partir do nome dos métodos (ex.: {@code
 * findByEmailIgnoreCase} → {@code WHERE lower(email) = lower(?)}). Queries mais específicas usam
 * {@code @Query} com JPQL.
 */
public interface UserRepository extends JpaRepository<User, UUID> {

  Optional<User> findByEmailIgnoreCase(String email);

  boolean existsByEmailIgnoreCase(String email);

  Optional<User> findByGoogleSubject(String googleSubject);

  Optional<User> findByAppleSubject(String appleSubject);

  /**
   * Pesquisa para iniciar uma conversa: parte do nome OU email exato.
   *
   * <p>Não aceitamos parte do email, para ninguém conseguir "varrer" os emails dos utilizadores.
   * O índice trigram (migração V2) torna o LIKE '%...%' rápido.
   */
  @Query(
      """
      SELECT u FROM User u
      WHERE u.id <> :excludeId
        AND (LOWER(u.name) LIKE LOWER(CONCAT('%', :query, '%')) OR LOWER(u.email) = LOWER(:query))
      ORDER BY u.name
      """)
  List<User> search(
      @Param("query") String query, @Param("excludeId") UUID excludeId, Pageable pageable);
}
