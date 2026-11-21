# Languify: guia de leitura, análise e testes

Guia para leres o projeto todo com método: **lês um bloco → respondes às perguntas → corres os testes → testas os endpoints → passas ao seguinte.**

No fim de cada bloco percebes uma parte do sistema e tens a prova de que funciona. Marca as caixas à medida que avanças.

**Como importar no Notion:** *Import → Text & Markdown* → escolhe este ficheiro. As caixas `[ ]` viram to-dos e os blocos de código ficam copiáveis.

---

## Como usar este guia

Para cada bloco:

1. **📖 Ler**: abre os ficheiros pela ordem indicada. Os caminhos são relativos a `backend/src/main/java/com/joshuacamilo/languify/` (ou a `frontend/lib/` na Parte 2).
2. **🧠 Perguntas**: tenta responder sem voltar ao código. Se não conseguires, volta a ler essa parte.
3. **🧪 Testes automáticos**: corre o teste do bloco.
4. **🌐 Endpoints**: testa à mão com `curl`. Copia e cola os comandos.
5. **📝 Notas**: escreve dúvidas, coisas que mudarias e perguntas para entrevista.

**Dois terminais abertos o tempo todo:**

| Terminal | Para quê |
|---|---|
| **T1** | A API a correr (`./mvnw spring-boot:run`). Vês aqui os logs de cada pedido. |
| **T2** | Testes (`./mvnw test ...`) e comandos `curl`. |

---

# Bloco 0: preparar o ambiente (uma vez)

- [ ] Instalar: JDK 21, Docker Desktop, IntelliJ, `jq` (`brew install jq`), Flutter (só para a Parte 2)
- [ ] Docker Desktop aberto (os testes de integração precisam dele)

```bash
# Na pasta do projeto
cd languify/backend
cp .env.example .env
openssl rand -base64 48          # copia o resultado
open -e .env                     # cola em JWT_SECRET=  e guarda

# Base de dados e Redis
docker compose up -d postgres redis
docker compose ps                # os dois têm de aparecer "healthy"
```

**T1: arrancar a API**
```bash
cd languify/backend
./mvnw spring-boot:run
```
Espera por `Started LanguifyApplication`. Se falhar, a primeira linha com `ERROR` ou `Caused by` diz porquê.

**T2: primeira verificação geral**
```bash
cd languify/backend
curl -s localhost:8080/actuator/health | jq       # {"status":"UP", ...}
./mvnw verify                                     # TODOS os testes (demora 1-3 min na 1.ª vez)
open target/site/jacoco/index.html                # cobertura de testes
```

- [ ] `health` está `UP`
- [ ] `./mvnw verify` termina com `BUILD SUCCESS`
- [ ] Swagger aberto: http://localhost:8080/swagger-ui.html

> Se `./mvnw verify` falhar, para aqui e resolve antes de continuar. Copia a primeira mensagem de erro e manda-ma.

---

# PARTE 1: BACKEND

## Bloco 1: visão geral e configuração

**📖 Ler**
- [ ] `backend/README.md` (todo: dá o mapa mental do resto)
- [ ] `backend/docs/adr/` (os 7 ficheiros, curtos)
- [ ] `backend/pom.xml`: que dependência serve para quê
- [ ] `src/main/resources/application.yml`, `application-dev.yml` e `application-prod.yml`
- [ ] `backend/.env.example` e `backend/docker-compose.yml`
- [ ] `LanguifyApplication.java`

**🧠 Perguntas**
- [ ] O que significa `${DEEPL_API_KEY:}` no YAML? E o que acontece se a variável não existir?
- [ ] Porque é que `open-in-view` está a `false` e `ddl-auto` a `none`?
- [ ] O que fazem as virtual threads e porque ajudam neste projeto?
- [ ] Que diferenças há entre os perfis `dev` e `prod`?
- [ ] Como é que o `.env` chega ao Spring? (procura `config.import`)

**🌐 Endpoints**
```bash
curl -s localhost:8080/actuator/health | jq
curl -s localhost:8080/actuator/info
curl -s localhost:8080/v3/api-docs | jq '.paths | keys'      # todas as rotas da API
```

**📝 Notas:**

---

## Bloco 2: modelo de dados

**📖 Ler**
- [ ] `src/main/resources/db/migration/V1__init_schema.sql`
- [ ] `src/main/resources/db/migration/V2__indexes_geo_and_search.sql`
- [ ] Entidades: `user/User.java`, `user/UserSettings.java`, `conversation/Conversation.java`, `conversation/Participant.java`, `conversation/Message.java`, `auth/RefreshToken.java`, `agent/AgentInsight.java`, `notification/DeviceToken.java`
- [ ] `language/SupportedLanguage.java` e `language/SupportedLanguageConverter.java`

**🧠 Perguntas**
- [ ] Porque é que a conversa tem uma lista de `Participant` em vez de `user1`/`user2`?
- [ ] O que é uma coluna `GENERATED ALWAYS AS ... STORED`? Quais são as duas que existem e para que servem?
- [ ] O que acontece às mensagens quando se apaga uma conversa? E aos participantes quando se apaga um utilizador? (procura `ON DELETE`)
- [ ] Para que serve cada índice da V2 (GiST, GIN, trigram)?
- [ ] Porque é que `UserSettings` é `@Embeddable` e não uma tabela?
- [ ] Porque é que as relações são `FetchType.LAZY`?

**🧪 Explorar a BD**
```bash
docker compose exec postgres psql -U languify -d languify -c '\dt'
docker compose exec postgres psql -U languify -d languify -c '\d conversations'
docker compose exec postgres psql -U languify -d languify -c '\d messages'
docker compose exec postgres psql -U languify -d languify -c 'select version, description, success from flyway_schema_history'
```

**🧪 Testes automáticos**
```bash
./mvnw test -Dtest=SupportedLanguageTest
```

**📝 Notas:**

---

## Bloco 3: fundações comuns (erros, segurança, rate limit)

**📖 Ler**
- [ ] `common/error/ApiException.java` e `common/error/GlobalExceptionHandler.java`
- [ ] `common/web/RequestIdFilter.java`, `common/web/PageResponse.java` e `common/web/CursorPage.java`
- [ ] `common/config/ClockConfig.java`, `common/config/WebMvcConfig.java` e `common/config/OpenApiConfig.java`
- [ ] `common/security/JwtProperties.java`, `CorsProperties.java` e **`JwtConfig.java`**
- [ ] **`common/security/SecurityConfig.java`** (lê duas vezes)
- [ ] `common/security/CurrentUserId.java`, `CurrentUserIdArgumentResolver.java`, `AuthenticatedUser.java` e `ProblemDetailSecurityHandlers.java`
- [ ] `common/ratelimit/RateLimiter.java`, `RateLimitFilter.java` e `RateLimitProperties.java`
- [ ] `language/LanguageController.java`

**🧠 Perguntas**
- [ ] Que rotas são públicas? Porque é que o `/ws` é público se o WebSocket exige login?
- [ ] O que é um ProblemDetail e porque é útil para a app?
- [ ] Como é que o `@CurrentUserId` corrige o problema do projeto antigo (`/profile/{id}`)?
- [ ] Como funciona o rate limiter "janela fixa"? O que acontece se o Redis cair?
- [ ] Porque é que o `RateLimitFilter` não é um `@Component`?
- [ ] Para que serve o `X-Request-Id`?

**🌐 Endpoints**
```bash
API=http://localhost:8080/api/v1

# Rota pública
curl -s $API/languages | jq

# Sem token → 401 no formato ProblemDetail
curl -si $API/users/me

# O X-Request-Id vem em todas as respostas (e aparece nos logs do T1)
curl -si $API/languages | grep -i x-request-id

# Rate limit: 25 pedidos seguidos ao login → os últimos dão 429
for i in $(seq 1 25); do
  curl -s -o /dev/null -w "%{http_code} " -X POST $API/auth/login \
    -H 'Content-Type: application/json' -d '{"email":"x@x.com","password":"x"}'
done; echo
```
- [ ] Vi os 401 e depois os 429
- [ ] Vi o `Retry-After` num 429: `curl -si -X POST $API/auth/login -H 'Content-Type: application/json' -d '{"email":"x@x.com","password":"x"}' | grep -i retry`

> Espera 1 minuto antes do bloco seguinte (o limite de auth reinicia).

**📝 Notas:**

---

## Bloco 4: autenticação

**📖 Ler**
- [ ] `auth/dto/*`: os 5 records de pedido/resposta
- [ ] **`auth/TokenService.java`**: access token, refresh token, rotação, deteção de reutilização
- [ ] `auth/RefreshTokenRepository.java` e `auth/RefreshTokenCleanupJob.java`
- [ ] **`auth/AuthService.java`**
- [ ] `auth/social/*`: `SocialTokenVerifier`, `OidcProperties`, `SocialIdentity` e `SocialProvider`
- [ ] `auth/AuthController.java`
- [ ] Teste: `src/test/java/.../auth/AuthIntegrationTest.java` e `support/AbstractIntegrationTest.java`

**🧠 Perguntas**
- [ ] Porque é que o access token dura 15 min e o refresh 30 dias?
- [ ] Porque guardamos o refresh token em hash? O que acontece se alguém roubar a BD?
- [ ] O que é a "deteção de reutilização" e porque precisa de `noRollbackFor`?
- [ ] Porque é que o login compara uma password mesmo quando o email não existe?
- [ ] Como é validado um token do Google? (assinatura, `iss` e `aud`: o que é cada um?)
- [ ] O que acontece se alguém entrar com Google usando um email que já tem conta?

**🧪 Testes automáticos**
```bash
./mvnw test -Dtest=AuthIntegrationTest
```

**🌐 Endpoints**
```bash
API=http://localhost:8080/api/v1
EMAIL="joshua-$(date +%s)@demo.dev"

# Registar
curl -s -X POST $API/auth/register -H 'Content-Type: application/json' \
  -d "{\"name\":\"Joshua\",\"email\":\"$EMAIL\",\"password\":\"password123\",\"nativeLanguage\":\"pt-PT\"}" | tee /tmp/auth.json | jq
TOKEN=$(jq -r .accessToken /tmp/auth.json)
REFRESH=$(jq -r .refreshToken /tmp/auth.json)

# Ver o que está dentro do JWT (o payload é só Base64, não está encriptado!)
echo $TOKEN | cut -d. -f2 | tr '_-' '/+' | base64 -d 2>/dev/null; echo

# Perfil com token
curl -s $API/users/me -H "Authorization: Bearer $TOKEN" | jq

# Email duplicado → 409
curl -s -X POST $API/auth/register -H 'Content-Type: application/json' \
  -d "{\"name\":\"X\",\"email\":\"$EMAIL\",\"password\":\"password123\",\"nativeLanguage\":\"pt-PT\"}" | jq

# Password fraca → 400 com erros por campo
curl -s -X POST $API/auth/register -H 'Content-Type: application/json' \
  -d '{"name":"X","email":"fraca@demo.dev","password":"123","nativeLanguage":"pt-PT"}' | jq

# Login errado → 401 / certo → 200
curl -s -X POST $API/auth/login -H 'Content-Type: application/json' -d "{\"email\":\"$EMAIL\",\"password\":\"errada123\"}" | jq
curl -s -X POST $API/auth/login -H 'Content-Type: application/json' -d "{\"email\":\"$EMAIL\",\"password\":\"password123\"}" | jq .user.name

# Refresh: funciona uma vez...
curl -s -X POST $API/auth/refresh -H 'Content-Type: application/json' -d "{\"refreshToken\":\"$REFRESH\"}" | jq .refreshToken
# ...reutilizar o mesmo → 401 (e todas as sessões da conta ficam revogadas: vê o WARN no T1)
curl -s -X POST $API/auth/refresh -H 'Content-Type: application/json' -d "{\"refreshToken\":\"$REFRESH\"}" | jq

# Os refresh tokens na BD (só hashes!)
docker compose exec postgres psql -U languify -d languify -c 'select left(token_hash,16) as hash, revoked_at is not null as revogado, expires_at from refresh_tokens order by created_at desc limit 5'
```

**📝 Notas:**

---

## Bloco 5: utilizadores e RGPD

**📖 Ler**
- [ ] `user/Role.java`, `VoiceType.java` e `ThemeMode.java`
- [ ] `user/dto/*` (6 records)
- [ ] `user/UserRepository.java`: a query `search`
- [ ] **`user/UserService.java`**: atenção a `updateSettings` e `deleteAccount`
- [ ] `user/UserController.java` e `user/AdminController.java`
- [ ] Teste: `user/UserAccountIntegrationTest.java`

**🧠 Perguntas**
- [ ] Porque é que a pesquisa aceita parte do nome mas só o email COMPLETO?
- [ ] O que acontece às localizações já guardadas quando alguém desliga o consentimento?
- [ ] Ao apagar a conta: o que é apagado e o que fica (e porquê)?
- [ ] Como está protegida a rota de admin? (são duas proteções)

**🧪 Testes automáticos**
```bash
./mvnw test -Dtest=UserAccountIntegrationTest
```

**🌐 Endpoints**: a partir daqui usa o script que prepara tudo:
```bash
source scripts/demo-users.sh        # cria Ana (pt-PT), Ben (en-US) e uma conversa → $ANA_TOKEN, $BEN_TOKEN, $CONV...
```
```bash
# Editar perfil
curl -s -X PATCH $API/users/me -H "Authorization: Bearer $ANA_TOKEN" -H 'Content-Type: application/json' \
  -d '{"name":"Ana Silva"}' | jq '{name, nativeLanguage}'

# Definições
curl -s $API/users/me/settings -H "Authorization: Bearer $ANA_TOKEN" | jq
curl -s -X PUT $API/users/me/settings -H "Authorization: Bearer $ANA_TOKEN" -H 'Content-Type: application/json' \
  -d '{"voiceType":"MALE","themeMode":"DARK","autoPlayTts":true,"locationConsent":true,"contextAwareTranslation":true}' | jq

# Pesquisar pessoas (repara que não vem o email)
curl -s "$API/users/search?q=Ben" -H "Authorization: Bearer $ANA_TOKEN" | jq

# Língua inválida → 400
curl -s -X PATCH $API/users/me -H "Authorization: Bearer $ANA_TOKEN" -H 'Content-Type: application/json' -d '{"nativeLanguage":"klingon"}' | jq

# Admin com utilizador normal → 403
curl -s $API/admin/users -H "Authorization: Bearer $ANA_TOKEN" | jq

# Exportação RGPD
curl -s $API/users/me/export -H "Authorization: Bearer $ANA_TOKEN" | jq '{exportedAt, profile: .profile.name, conversas: (.conversations | length)}'
```
- [ ] **Desafio:** torna a Ana ADMIN pela BD, faz login outra vez (o papel vai DENTRO do token, por isso é preciso um token novo) e repete o pedido de admin:
```bash
docker compose exec postgres psql -U languify -d languify -c "update users set role='ADMIN' where email='$ANA_EMAIL'"
ANA_TOKEN=$(curl -s -X POST $API/auth/login -H 'Content-Type: application/json' \
  -d "{\"email\":\"$ANA_EMAIL\",\"password\":\"password123\"}" | jq -r .accessToken)
curl -s $API/admin/users -H "Authorization: Bearer $ANA_TOKEN" | jq '.content[] | {name, role}'
```

**📝 Notas:**

---

## Bloco 6: conversas

**📖 Ler**
- [ ] `conversation/ConversationType.java`, `ConversationStatus.java` e `InputType.java`
- [ ] `conversation/ConversationRepository.java` e `ParticipantRepository.java`: as queries JPQL
- [ ] `conversation/ConversationQueries.java`: SQL com `JdbcClient` (não lidas, nº de mensagens e a listagem filtrada)
- [ ] `conversation/ConversationFilter.java` e `language/LanguageSearch.java`: pesquisa por pessoa, cidade ou língua
- [ ] `conversation/dto/*` e `conversation/event/*`
- [ ] `location/GeoPoint.java`, `ResolvedLocation.java`, `LocationService.java`, `ReverseGeocoder.java` e `LocationProperties.java`
- [ ] **`conversation/ConversationService.java`**: atenção ao `TransactionTemplate` e ao `requireMembership`
- [ ] `conversation/ConversationController.java`
- [ ] Teste: `conversation/ConversationAccessIntegrationTest.java`

**🧠 Perguntas**
- [ ] Porque é que um utilizador de fora recebe **404** e não 403?
- [ ] O que evita conversas duplicadas entre as mesmas duas pessoas?
- [ ] Porque é que a localização é resolvida FORA da transação? (lê a ADR 0006)
- [ ] Porque arredondamos as coordenadas a 3 casas decimais?
- [ ] O que é um "evento de domínio" e quem reage ao `ConversationCreatedEvent`?
- [ ] Como é que a lista de conversas evita o problema N+1? (vê o `toListResponses`)
- [ ] Porque é que mudar a língua só é permitido no cara-a-cara?

**🧪 Testes automáticos**
```bash
./mvnw test -Dtest='ConversationAccessIntegrationTest,LanguageSearchTest'
```

**🌐 Endpoints**
```bash
# Lista de conversas
curl -s $API/conversations -H "Authorization: Bearer $ANA_TOKEN" | jq '.content[] | {id, type, status, outro: .participants[1].displayName}'

# Criar outra vez → devolve a MESMA (200 em vez de 201)
curl -s -o /dev/null -w "%{http_code}\n" -X POST $API/conversations/remote -H "Authorization: Bearer $ANA_TOKEN" \
  -H 'Content-Type: application/json' -d "{\"inviteeId\":\"$BEN_ID\"}"

# Cara-a-cara
curl -s -X POST $API/conversations/face-to-face -H "Authorization: Bearer $ANA_TOKEN" -H 'Content-Type: application/json' \
  -d '{"guestName":"Taxista","guestLanguage":"es-ES"}' | tee /tmp/f2f.json | jq '{id, type, participants: [.participants[] | {displayName, language, guest}]}'
F2F=$(jq -r .id /tmp/f2f.json)
GUEST=$(jq -r '.participants[] | select(.guest) | .id' /tmp/f2f.json)

# Histórico: filtro por tipo e pesquisa ("espanhol", "Español" e "es" dão o mesmo)
curl -s "$API/conversations?type=FACE_TO_FACE" -H "Authorization: Bearer $ANA_TOKEN" | jq '.content[] | {id, type, messageCount}'
curl -s "$API/conversations?q=espanhol" -H "Authorization: Bearer $ANA_TOKEN" | jq '.totalElements'

# Cara-a-cara: afinal o convidado fala francês (botão de língua da metade de cima)
curl -s -X PATCH $API/conversations/$F2F/participants/$GUEST -H "Authorization: Bearer $ANA_TOKEN" \
  -H 'Content-Type: application/json' -d '{"language":"fr-FR"}' | jq '[.participants[] | {displayName, language}]'
curl -s -X PATCH $API/conversations/$F2F/participants/$GUEST -H "Authorization: Bearer $ANA_TOKEN" \
  -H 'Content-Type: application/json' -d '{"language":"es-ES"}' > /dev/null   # volta ao espanhol (o Bloco 9 usa-o)

# Um "intruso" (regista um 3.º utilizador) → 404
EVE=$(curl -s -X POST $API/auth/register -H 'Content-Type: application/json' \
  -d "{\"name\":\"Eve\",\"email\":\"eve-$(date +%s)@demo.dev\",\"password\":\"password123\",\"nativeLanguage\":\"fr-FR\"}" | jq -r .accessToken)
curl -s $API/conversations/$CONV -H "Authorization: Bearer $EVE" | jq

# O Ben não pode apagar (não foi ele que criou) → 403
curl -s -X DELETE $API/conversations/$CONV -H "Authorization: Bearer $BEN_TOKEN" | jq
```

**📝 Notas:**

---

## Bloco 7: tradução

**📖 Ler**
- [ ] `translation/TranslationRequest.java`, `TranslationResult.java` e `TranslationOutcome.java`
- [ ] `translation/TranslationProvider.java` (a interface: padrão Strategy)
- [ ] `translation/provider/MockTranslationProvider.java`, `DeeplTranslationProvider.java` e `LibreTranslateTranslationProvider.java`
- [ ] `translation/TranslationProperties.java` e `TranslationCache.java`
- [ ] **`translation/TranslationService.java`**: retry, circuit breaker, fallback e cache
- [ ] `translation/TranslationController.java`
- [ ] Testes: `translation/TranslationServiceTest.java` e `translation/DeeplTranslationProviderTest.java`

**🧠 Perguntas**
- [ ] Como se acrescenta um fornecedor novo (ex.: Google Translate)? Que ficheiros mudam?
- [ ] Qual é a diferença entre **retry** e **circuit breaker**?
- [ ] O que acontece se TODOS os fornecedores falharem?
- [ ] Porque é que a chave da cache é um hash e não o texto?
- [ ] Porque é que os pedidos COM contexto não usam cache?
- [ ] Como é que o `DeeplTranslationProviderTest` testa o DeepL sem chamar a API real?

**🧪 Testes automáticos**
```bash
./mvnw test -Dtest='TranslationServiceTest,DeeplTranslationProviderTest'
```

**🌐 Endpoints**
```bash
# Com o mock (sem chaves)
curl -s -X POST $API/translate -H "Authorization: Bearer $ANA_TOKEN" -H 'Content-Type: application/json' \
  -d '{"text":"Bom dia, tudo bem?","target":"en-US"}' | jq

# Repete o MESMO pedido → o provider passa a "cache"
curl -s -X POST $API/translate -H "Authorization: Bearer $ANA_TOKEN" -H 'Content-Type: application/json' \
  -d '{"text":"Bom dia, tudo bem?","target":"en-US"}' | jq .provider

# Ver a cache no Redis
docker compose exec redis redis-cli --scan --pattern 'tr:*'
```
- [ ] **Tradução real (grátis):** cria uma chave em https://www.deepl.com/pro-api, põe-na em `DEEPL_API_KEY` no `.env`, reinicia o T1 e repete com outro texto. O `provider` passa a `deepl`.
- [ ] **Alternativa open source:** `docker compose --profile translation up -d libretranslate` (demora a descarregar os modelos), põe `LIBRETRANSLATE_URL=http://localhost:5000` no `.env` e reinicia o T1.
- [ ] **Testar o fallback:** com o DeepL configurado, põe uma chave errada no `.env`, reinicia e traduz. No T1 aparece "Fornecedor deepl falhou" e o resultado vem do seguinte (`mock`).

**📝 Notas:**

---

## Bloco 8: voz

**📖 Ler**
- [ ] `speech/SpeechProperties.java`, `AudioInput.java` e `TranscriptionResult.java`
- [ ] `speech/SpeechToTextProvider.java`, `MockSpeechToTextProvider.java` e `WhisperSpeechToTextProvider.java` (repara no `@ConditionalOnProperty`)
- [ ] **`speech/AudioValidator.java`** (magic bytes)
- [ ] `speech/SpeechService.java`
- [ ] Teste: `speech/AudioValidatorTest.java`

**🧠 Perguntas**
- [ ] Porque não confiamos no nome do ficheiro nem no Content-Type?
- [ ] Como é que o Spring escolhe entre o Whisper e o mock?
- [ ] Porque é que aqui uma falha dá 503 e na tradução não?

**🧪 Testes automáticos**
```bash
./mvnw test -Dtest=AudioValidatorTest
```

**🌐 Endpoints**
```bash
# Gera um áudio de verdade com a voz do Mac
say -v Joana "Olá, onde fica a estação de comboios?" -o /tmp/voz.wav --file-format=WAVE --data-format=LEI16@16000

# Envia (com o STT mock, a transcrição é uma frase fixa)
curl -s -X POST $API/conversations/$CONV/messages/audio -H "Authorization: Bearer $ANA_TOKEN" \
  -F "file=@/tmp/voz.wav;type=audio/wav" | jq '{inputType, originalText, translatedText}'

# Ficheiro falso com extensão de áudio → 400
echo "não sou áudio" > /tmp/falso.m4a
curl -s -X POST $API/conversations/$CONV/messages/audio -H "Authorization: Bearer $ANA_TOKEN" \
  -F "file=@/tmp/falso.m4a;type=audio/mp4" | jq
```
- [ ] **Whisper real:** põe `STT_PROVIDER=whisper` e `STT_API_KEY` (OpenAI ou Groq) no `.env`, reinicia o T1 e envia o `/tmp/voz.wav`. Agora a transcrição é o que disseste.

**📝 Notas:**

---

## Bloco 9: mensagens (o coração do projeto)

**📖 Ler**
- [ ] **`conversation/MessageService.java`** (lê devagar: é o pipeline completo)
- [ ] `conversation/MessageRepository.java`: `findBefore` e o `DISTINCT ON`
- [ ] `conversation/ConversationQueries.java`: `searchMessages` (full-text)
- [ ] `conversation/MessageController.java`
- [ ] `agent/AgentProperties.java` (é usado aqui)
- [ ] Teste: `conversation/MessageFlowIntegrationTest.java`

**🧠 Perguntas**
- [ ] Quais são as 3 fases de `sendText` e porque estão separadas?
- [ ] No modo cara-a-cara, como sabe o servidor quem está a falar?
- [ ] Porque é que a paginação é por cursor e não por página?
- [ ] O que acontece entre "INSERT da mensagem" e "o Ben recebe-a"? Quem dispara o quê?
- [ ] Porque é que a pesquisa usa a configuração `'simple'` e não `'portuguese'`?

**🧪 Testes automáticos**
```bash
./mvnw test -Dtest=MessageFlowIntegrationTest
```

**🌐 Endpoints**
```bash
# Ana envia 3 mensagens
for t in "Olá Ben!" "Onde fica o melhor café de Lisboa?" "Podemos encontrar-nos às 18h?"; do
  curl -s -X POST $API/conversations/$CONV/messages -H "Authorization: Bearer $ANA_TOKEN" \
    -H 'Content-Type: application/json' -d "{\"text\":\"$t\"}" | jq -c '{originalText, translatedText, translationProvider, translationLatencyMs}'
done

# O Ben vê as mensagens (mais recentes primeiro) e as não lidas
curl -s "$API/conversations/$CONV/messages?limit=2" -H "Authorization: Bearer $BEN_TOKEN" | jq '{n: (.items|length), nextCursor}'
curl -s $API/conversations -H "Authorization: Bearer $BEN_TOKEN" | jq '.content[0] | {unreadCount, ultima: .lastMessage.translatedText}'

# Página seguinte com o cursor
CURSOR=$(curl -s "$API/conversations/$CONV/messages?limit=2" -H "Authorization: Bearer $BEN_TOKEN" | jq -r .nextCursor)
curl -s "$API/conversations/$CONV/messages?limit=2&before=$CURSOR" -H "Authorization: Bearer $BEN_TOKEN" | jq '[.items[].originalText]'

# Marcar como lida → unreadCount volta a 0
curl -s -o /dev/null -w "%{http_code}\n" -X POST $API/conversations/$CONV/read -H "Authorization: Bearer $BEN_TOKEN"

# Pesquisa full-text (experimenta também "café -lisboa" e "\"melhor café\"")
curl -s -G $API/messages/search --data-urlencode "q=café" -H "Authorization: Bearer $ANA_TOKEN" | jq '.[] | {originalText, otherParticipantName}'

# Cara-a-cara (variáveis do Bloco 6): o convidado fala espanhol
curl -s -X POST $API/conversations/$F2F/messages -H "Authorization: Bearer $ANA_TOKEN" -H 'Content-Type: application/json' \
  -d "{\"text\":\"¿Cuánto cuesta ir al aeropuerto?\",\"speakerParticipantId\":\"$GUEST\"}" | jq '{originalLanguage, targetLanguage, translatedText}'
```

**📝 Notas:**

---

## Bloco 10: tempo real (WebSocket + Redis)

**📖 Ler**
- [ ] `realtime/WebSocketConfig.java`
- [ ] **`realtime/StompAuthChannelInterceptor.java`**
- [ ] `realtime/RealtimeEvent.java` e `RealtimeEnvelope.java`
- [ ] **`realtime/RealtimePublisher.java`** e **`realtime/RedisRealtimeRelay.java`** (lê os dois juntos) e `RedisRealtimeConfig.java`
- [ ] `realtime/RealtimeEventListener.java`: `@TransactionalEventListener(AFTER_COMMIT)`
- [ ] `realtime/RealtimeController.java`
- [ ] `realtime/PresenceService.java` e `PresenceEventListener.java`
- [ ] Teste: `realtime/WebSocketIntegrationTest.java`

**🧠 Perguntas**
- [ ] Onde é validado o token no WebSocket? E o que impede alguém de subscrever a conversa de outra pessoa?
- [ ] Porque é que os eventos passam pelo Redis em vez de irem diretos para o broker? (ADR 0004)
- [ ] Porque é que o evento só é publicado DEPOIS do commit?
- [ ] Como é que a presença ("online") se limpa sozinha se o servidor morrer?

**🧪 Testes automáticos**
```bash
./mvnw test -Dtest=WebSocketIntegrationTest
```

**🌐 Ver o pub/sub a acontecer**: abre um **T3**:
```bash
cd languify/backend
docker compose exec redis redis-cli SUBSCRIBE languify:realtime
```
No **T2**, envia uma mensagem:
```bash
curl -s -X POST $API/conversations/$CONV/messages -H "Authorization: Bearer $ANA_TOKEN" \
  -H 'Content-Type: application/json' -d '{"text":"Isto passou pelo Redis!"}' > /dev/null
```
- [ ] Vi o evento `MESSAGE_CREATED` aparecer no T3: é exatamente o que as apps recebem.
- [ ] (Depois da Parte 2) Com a app aberta: `docker compose exec redis redis-cli --scan --pattern 'presence:*'`

**📝 Notas:**

---

## Bloco 11: agente contextual (IA)

**📖 Ler**
- [ ] `src/main/resources/prompts/*.st` (os 4 prompts)
- [ ] `agent/AgentConfig.java` e `agent/AgentPrompts.java`
- [ ] `agent/InsightType.java`, `AgentInsight.java`, `AgentInsightRepository.java` e `agent/dto/*`
- [ ] **`agent/AgentService.java`**
- [ ] `agent/AgentController.java`
- [ ] `agent/AgentOutputs.java`: os records que o modelo preenche (structured output) e como se guardam em JSON
- [ ] `translation/provider/LlmTranslationProvider.java`

**🧠 Perguntas**
- [ ] Como é que o código se protege de prompt injection?
- [ ] Como se controlam os custos? (são 2 mecanismos)
- [ ] O que é "structured output" e onde é usado?
- [ ] Quando é que a tradução usa o LLM e quando usa o DeepL?

**🌐 Endpoints (grátis com Ollama)**
```bash
brew install ollama
ollama serve &              # ou abre a app Ollama
ollama pull llama3.1
```
No `.env`: `AGENT_ENABLED=true`, `LLM_BASE_URL=http://localhost:11434`, `LLM_API_KEY=ollama` e `LLM_MODEL=llama3.1`. Reinicia o T1 e faz `source scripts/demo-users.sh` outra vez.
```bash
curl -s $API/agent/status -H "Authorization: Bearer $ANA_TOKEN" | jq

# Mensagem com calão para explicar
MSG=$(curl -s -X POST $API/conversations/$CONV/messages -H "Authorization: Bearer $ANA_TOKEN" \
  -H 'Content-Type: application/json' -d '{"text":"Bué da fixe, mas tás a gozar comigo?"}' | jq -r .id)
curl -s -X POST $API/messages/$MSG/explanation -H "Authorization: Bearer $BEN_TOKEN" | jq
curl -s -X POST $API/messages/$MSG/explanation -H "Authorization: Bearer $BEN_TOKEN" | jq .cached   # true (veio da BD)

curl -s $API/conversations/$CONV/suggestions -H "Authorization: Bearer $BEN_TOKEN" | jq
curl -s -X POST $API/conversations/$CONV/summary -H "Authorization: Bearer $BEN_TOKEN" | jq
```
- [ ] A explicação vem estruturada: `explanation`, `terms[]` (`term` → `meaning`) e `culturalNote`. É o formato que o painel do agente da app desenha (ver `agent/AgentOutputs.java`).
- [ ] O resumo traz `summary` + `pending[]` (o cartão «Pendente» da app).
- [ ] Repara no `translationProvider` das mensagens novas: com contexto passa a `llm`.
- [ ] Sem o agente (`AGENT_ENABLED=false`), os endpoints dão 503 `agent_disabled`.

**📝 Notas:**

---

## Bloco 12: mapa (PostGIS)

**📖 Ler**
- [ ] **`location/MapQueries.java`**: `ST_SnapToGrid`, `ST_DWithin` e `ST_Distance`
- [ ] `location/MapController.java`: como o zoom vira tamanho de célula; o `/map/conversations` (cartão do mapa)
- [ ] `conversation/ConversationFilter.java`, `ConversationQueries.filterClause(...)` e `language/LanguageSearch.java`: os filtros `type` e `q` partilhados pelo Histórico e pelo Mapa

**🧠 Perguntas**
- [ ] Como é que o agrupamento muda com o zoom?
- [ ] Qual é a diferença entre `geometry` e `geography`?
- [ ] Porque é que a coluna `location` nunca é escrita pela app?
- [ ] O `filterClause` monta SQL dinâmico. Porque é que isso continua seguro contra SQL injection?

**🌐 Endpoints**
```bash
# Consentimento ON (Bloco 5) e conversas com localização em 3 cidades
for coords in "38.7223,-9.1393" "41.1579,-8.6291" "40.4168,-3.7038"; do
  LAT=${coords%,*}; LNG=${coords#*,}
  OTHER=$(curl -s -X POST $API/auth/register -H 'Content-Type: application/json' \
    -d "{\"name\":\"Pessoa\",\"email\":\"p-$RANDOM-$(date +%s)@demo.dev\",\"password\":\"password123\",\"nativeLanguage\":\"en-US\"}" | jq -r .user.id)
  curl -s -X POST $API/conversations/remote -H "Authorization: Bearer $ANA_TOKEN" -H 'Content-Type: application/json' \
    -d "{\"inviteeId\":\"$OTHER\",\"location\":{\"latitude\":$LAT,\"longitude\":$LNG}}" | jq -c .location
done

# Zoom afastado (Península Ibérica) vs aproximado
curl -s "$API/map/clusters?minLat=35&minLng=-10&maxLat=44&maxLng=4&zoom=3" -H "Authorization: Bearer $ANA_TOKEN" | jq -c '.[] | {count, latitude, longitude}'
curl -s "$API/map/clusters?minLat=35&minLng=-10&maxLat=44&maxLng=4&zoom=8" -H "Authorization: Bearer $ANA_TOKEN" | jq -c '.[] | {count, latitude, longitude}'

# Cada cluster traz o "bounds"; o cartão da app pede as conversas desse retângulo
curl -s "$API/map/clusters?minLat=35&minLng=-10&maxLat=44&maxLng=4&zoom=8" -H "Authorization: Bearer $ANA_TOKEN" | jq -c '.[0].bounds'
curl -s "$API/map/conversations?minLat=38&minLng=-10&maxLat=39.5&maxLng=-8" -H "Authorization: Bearer $ANA_TOKEN" | jq -c '.[] | {id, location, messageCount}'

curl -s "$API/map/nearby?lat=38.72&lng=-9.14&radiusKm=400" -H "Authorization: Bearer $ANA_TOKEN" | jq -c '.[] | {distanceMeters, languages}'
curl -s $API/map/stats -H "Authorization: Bearer $ANA_TOKEN" | jq

# A coluna calculada pelo PostGIS
docker compose exec postgres psql -U languify -d languify -c "select latitude, longitude, ST_AsText(location) from conversations where location is not null limit 3"
```
- [ ] **Cidade/país:** põe `GEOCODING_ENABLED=true` no `.env`, reinicia, cria outra conversa com localização: o `city` vem preenchido (OpenStreetMap).
- [ ] **RGPD:** desliga o `locationConsent` nas definições e volta a ver os clusters (as localizações desaparecem).

> Se receberes 429 ao registar estas pessoas, espera 1 minuto (rate limit de autenticação).

**📝 Notas:**

---

## Bloco 13: notificações push

**📖 Ler**
- [ ] `notification/*`: `NotificationEventListener` → `NotificationService` → `PushSender` (`LoggingPushSender` / `FcmPushSender`)
- [ ] `notification/DeviceToken.java`, `DeviceService.java` e `DeviceController.java`

**🧠 Perguntas**
- [ ] Porque é que só se notifica quem está offline?
- [ ] Para que serve o `@Async` aqui?
- [ ] O que acontece a um token de um telemóvel onde a app foi desinstalada?

**🌐 Endpoints**
```bash
curl -s -o /dev/null -w "%{http_code}\n" -X POST $API/devices -H "Authorization: Bearer $BEN_TOKEN" \
  -H 'Content-Type: application/json' -d '{"token":"token-de-teste","platform":"ANDROID"}'
curl -s -X POST $API/conversations/$CONV/messages -H "Authorization: Bearer $ANA_TOKEN" \
  -H 'Content-Type: application/json' -d '{"text":"Notificação!"}' > /dev/null
```
- [ ] No T1 aparece uma linha `[push simulado] '<nome da Ana>': [en-US] Notificação!` (o Ben não está ligado por WebSocket, por isso conta como "offline")

**📝 Notas:**

---

## Bloco 14: os testes como documentação

**📖 Ler**
- [ ] `src/test/resources/application-test.yml`
- [ ] `support/AbstractIntegrationTest.java`: Testcontainers e o padrão "singleton containers"
- [ ] Relê todos os testes de uma vez: cada nome de método é uma regra do sistema

**🧠 Perguntas**
- [ ] Porque é que os testes usam PostgreSQL real em vez de H2?
- [ ] Qual é a diferença entre os testes unitários e os de integração aqui?
- [ ] Que cenário importante NÃO está testado? (escreve-o nas notas: é um bom exercício para fazeres tu)

**🧪 Testes automáticos**
```bash
./mvnw verify
open target/site/jacoco/index.html      # que classes têm menos cobertura?
```

**📝 Notas:**

---

## Bloco 15: produção (Docker, CI, observabilidade, carga)

**📖 Ler**
- [ ] `backend/Dockerfile` e `backend/.dockerignore`
- [ ] `backend/docker-compose.yml` (outra vez, agora com os perfis)
- [ ] `backend/docker/prometheus/prometheus.yml` e `backend/docker/grafana/**`
- [ ] `.github/workflows/backend.yml`
- [ ] `backend/load-tests/messages.js`

**🧠 Perguntas**
- [ ] Porque é que o Dockerfile tem duas fases? E o que ganha com as "camadas"?
- [ ] Porque é que o container não corre como root?
- [ ] Em que momento o CI publica a imagem Docker?

**🧪 Tudo em Docker**
```bash
# Pára a API do T1 (Ctrl+C) e corre tudo em containers
docker compose up -d --build
docker compose logs -f api            # Ctrl+C para sair dos logs

# Observabilidade
docker compose --profile observability up -d
open http://localhost:3000            # Grafana (admin/admin) → Dashboards → Languify
curl -s localhost:8080/actuator/prometheus | grep '^languify_'

# Teste de carga: desliga primeiro o rate limit. Acrescenta ao .env a linha
#   LANGUIFY_RATELIMIT_ENABLED=false
# e faz: docker compose up -d api   (no fim, apaga a linha e volta a subir)
brew install k6
k6 run load-tests/messages.js
```
- [ ] Vi o dashboard a mexer durante o teste de carga
- [ ] Apontei o p95 do `http_req_duration{name:send}` (fica bem no README e no CV)

**📝 Notas:**

---

## Bloco 16: verificação final do backend

```bash
./mvnw verify                      # testes automáticos
./scripts/smoke-test.sh            # ~55 verificações contra a API a correr
```
- [ ] `BUILD SUCCESS`
- [ ] Smoke test: `0 ❌`

---

# PARTE 2: APP (FLUTTER)

Os caminhos são relativos a `frontend/lib/`. O backend tem de estar a correr (`docker compose up -d` em `backend/`). A app segue o design «Languify · Legenda» (Claude Design): cada ecrã diz no comentário do topo de que artboard vem.

## Bloco F0: preparar a app (uma vez)

```bash
cd languify/frontend
flutter create --org com.joshuacamilo --project-name languify_app --platforms android,ios .
rm -f test/widget_test.dart
flutter pub get
```
- [ ] Configuração nativa feita (secção *Configuração nativa* do `frontend/README.md`)
- [ ] `flutter analyze`: sem erros
- [ ] `flutter test`: tudo verde
- [ ] `flutter run` abre a app no emulador

---

## Bloco F1: design system (tokens e widgets Lg)

**📖 Ler**: `core/theme/lg_colors.dart`, `core/theme/lg_text.dart`, `core/theme/app_theme.dart` e depois `shared/widgets/lg/*` (começa por `lg_icon.dart`, `lg_buttons.dart`, `lg_message.dart` e `lg_mic.dart`)

**🧠 Perguntas**
- [ ] O que é um `ThemeExtension` e porque é que as cores vivem num (`context.lg`) em vez do `ColorScheme`?
- [ ] Porque é que os ícones são SVG copiados do design em vez de `Icons.*`?
- [ ] Onde está a regra "toque mínimo de 48 px" no código? (procura `minHeight: 48`)
- [ ] O que faz o `context.reduceMotion` e onde é usado?

**🧪 Testar**
- [ ] Perfil → Tema → Escuro: tudo muda de uma vez (incluindo a conversa, que no design é o artboard «C-ConversaEscuro»)
- [ ] Definições do telemóvel → letra maior: os ecrãs continuam legíveis
- [ ] Ativa "reduzir movimento" no sistema: os esqueletos deixam de "respirar" e o microfone deixa de pulsar

---

## Bloco F2: arranque, onboarding, língua e login

**📖 Ler**: `main.dart`, `app.dart`, `core/router/app_router.dart`, `core/storage/preferences.dart`, `features/onboarding/**`, `features/auth/**`, `core/network/*` e `core/storage/token_storage.dart`

**🧠 Perguntas**
- [ ] Porque é que as `SharedPreferences` são carregadas no `main()` antes do `runApp`?
- [ ] Como é que o router decide entre `/welcome`, `/login` e `/conversations`?
- [ ] A língua escolhida antes de haver conta: onde fica e quando chega ao servidor?
- [ ] Explica o `AuthInterceptor`: o que acontece quando chega um 401? Porque é que o retry usa um Dio "limpo"?

**🧪 Testar**
```bash
flutter test test/api_error_test.dart
flutter run
```
- [ ] 1.º arranque: 3 passos do onboarding → «Qual é a tua língua?» → Login
- [ ] «Saltar» vai direto para a língua; pesquisar «klingon» mostra o estado vazio
- [ ] Criar conta com email: password curta → erro por baixo do campo; email repetido → «Este email já tem conta»
- [ ] Fecha e volta a abrir a app: entra direto nas Conversas
- [ ] Modo avião no login: banner «Sem ligação» e botões desligados

---

## Bloco F3: conversas e nova conversa

**📖 Ler**: `features/conversations/data/*`, `application/conversations_controller.dart`, `presentation/conversations_screen.dart`, `presentation/new_conversation_screen.dart`

**🧪 Testar**
```bash
flutter test test/models_test.dart test/formatters_test.dart
```
- [ ] Nova conversa → escreve «Ben» → «Conversar» → abre a conversa
- [ ] Envia uma mensagem pelo `curl` como Ben e puxa a lista para baixo: hora a coral, última mensagem a negrito e o número de não lidas
- [ ] Conta nova sem conversas: estado «Ainda não tens conversas»

---

## Bloco F4: tempo real

**📖 Ler**: **`features/realtime/realtime_client.dart`** e **`features/conversations/application/chat_controller.dart`** (repara nas `PendingMessage`)

**🧠 Perguntas**
- [ ] Como funciona a reconexão (backoff)?
- [ ] Porque é que o `_addMessage` ignora duplicados?
- [ ] O que é um envio "otimista" e como é que a app mostra «A enviar» / «Tentar de novo»?

**🧪 Testar** (2 contas: emulador Android + simulador iOS, ou app + `curl`)
- [ ] Mensagem enviada de um lado aparece no outro sem recarregar
- [ ] «A escrever…» aparece no cabeçalho enquanto o outro escreve
- [ ] «Entregue» passa a «Lida» (✓✓ coral) quando o outro abre a conversa
- [ ] Modo avião e enviar: fica «A enviar» e depois «Não foi possível enviar · Tentar de novo»

---

## Bloco F5: ecrã da conversa (texto, voz e TTS)

**📖 Ler**: `presentation/chat_screen.dart`, **`application/voice_session.dart`**, `presentation/widgets/voice_panel.dart`, `core/services/audio_recorder_service.dart` e `core/services/tts_service.dart`

**🧠 Perguntas**
- [ ] Quais são as fases da `VoiceSession` e o que muda no ecrã em cada uma?
- [ ] Como é que a app sabe quando passar de «A processar» para «A traduzir»?
- [ ] Porque é que toques com menos de meio segundo não são enviados?

**🧪 Testar**
- [ ] Tocar numa mensagem troca o destaque entre original e tradução
- [ ] Microfone → fala → toca outra vez → «A processar…» → «A traduzir…» → «Enviada» com a tradução
- [ ] A onda de som mexe com a tua voz
- [ ] Recusa a permissão do microfone → aparece o aviso «Sem acesso ao microfone · Abrir definições»
- [ ] «Ouvir» numa mensagem recebida lê a tradução em voz alta
- [ ] Subir até ao topo numa conversa com 30+ mensagens → carrega as anteriores

---

## Bloco F6: cara-a-cara

**📖 Ler**: `presentation/face_to_face_screen.dart` e `shared/models/guest_strings.dart`

**🧪 Testar**
- [ ] Conversas → cartão Cara-a-cara → a metade de cima está rodada e em inglês
- [ ] Toca em «English» na metade de cima → escolhe 日本語 → a metade de cima passa a japonês (PATCH no backend)
- [ ] Fala na metade de baixo → a de cima mostra a tradução e a app lê-a em voz alta
- [ ] Botão ⇅ troca os lados; ✕ sai (se ninguém falou, a conversa é apagada; senão fica terminada no Histórico)

---

## Bloco F7: agente na app

**📖 Ler**: `features/agent/**`

**🧪 Testar** (com o agente ligado, Bloco 11)
- [ ] «Agente» no cabeçalho → Explicar mostra termos e «Diferença cultural»
- [ ] «Explicar» por baixo de uma mensagem recebida → explica essa mensagem
- [ ] Sugestões → tocar numa envia-a
- [ ] Resumo → chips, resumo, «Pendente» e «Copiar resumo»
- [ ] Com o agente desligado, o botão «Agente» não aparece

---

## Bloco F8: mapa, histórico, detalhe, perfil e privacidade

**📖 Ler**: `features/map/**`, `features/history/**`, `presentation/conversation_detail_screen.dart`, `features/profile/**`, `shared/widgets/lg/lg_map.dart`

**🧪 Testar**
- [ ] Histórico: grupos «Hoje / Ontem / Esta semana / mês», filtros Remotas / Cara-a-cara, pesquisa por «espanhol» ou pelo nome de uma pessoa
- [ ] Tocar numa conversa → Detalhe com data, nº de mensagens, línguas, local, mini-mapa e resumo do agente
- [ ] Mapa (com as conversas do Bloco 12): círculos com o nome da cidade; tocar num → cartão com as conversas e «Ver as N no histórico»
- [ ] Perfil → desliga a localização → no Mapa aparece «A localização está desligada · Ativar»
- [ ] Perfil → voz, leitura automática e tema gravam logo (desliga a API para ver o «Não foi possível guardar»)
- [ ] Privacidade → Exportar → «Descarregar» abre a folha de partilha com o JSON
- [ ] Privacidade → Apagar conta (com uma conta de teste!) → só deixa depois de escrever APAGAR → volta ao início

---

## Bloco F9: verificação final da app

```bash
flutter analyze
flutter test
```
- [ ] Sem erros
- [ ] Tudo verde
- [ ] Percorri os estados de cada ecrã (vazio, a carregar, erro, sem rede) com o modo avião

---

# Depois da análise

- [ ] Lista nas notas o que mudarias (é o melhor sinal de que percebeste o código)
- [ ] Escreve, por palavras tuas, como explicarias numa entrevista: o fluxo de uma mensagem, a autenticação com refresh rotativo, o tempo real com Redis e a resiliência da tradução
- [ ] Segue o `docs/ROADMAP.md` para deploy e publicação

## Resolução rápida de problemas

| Sintoma | Causa provável |
|---|---|
| `JWT_SECRET não está definido` | Falta o `.env` ou está vazio (Bloco 0) |
| Testes "skipped" | O Docker não está a correr |
| `Connection refused` no curl | A API não está a correr no T1 |
| 401 nos comandos depois de uns minutos | O token expirou (15 min) → `source scripts/demo-users.sh` |
| 429 | Rate limit: espera 1 minuto |
| Flyway: `checksum mismatch` | Alteraste uma migração já aplicada → `docker compose down -v` e volta a subir (apaga os dados) |
| App no emulador não liga | A API tem de estar em `localhost:8080` no Mac; o emulador usa `10.0.2.2` |
