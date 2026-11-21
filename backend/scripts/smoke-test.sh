#!/usr/bin/env bash
# =====================================================================
# smoke-test.sh — testa os endpoints principais contra a API a correr.
#
#     ./scripts/smoke-test.sh                      (http://localhost:8080)
#     API_URL=https://api.exemplo.com ./scripts/smoke-test.sh
#
# Não substitui os testes automáticos (./mvnw verify); serve para confirmar
# que a app a CORRER (Docker, servidor) responde como esperado.
#
# Notas:
#  - Corre contra a configuração "dev" (tradução e voz mock). Com DeepL/Whisper
#    reais também funciona; só os textos traduzidos mudam.
#  - O rate limit de autenticação é 20 pedidos/minuto por IP: espera 1 minuto
#    antes de correr o script outra vez.
# Requer: curl e jq.
# =====================================================================
set -uo pipefail

BASE="${API_URL:-http://localhost:8080}"
API="$BASE/api/v1"
PASS=0
FAIL=0
BODY=""
TMP="$(mktemp)"
trap 'rm -f "$TMP" "$TMP.wav"' EXIT

command -v jq >/dev/null || { echo "Falta o jq: brew install jq"; exit 1; }

# check DESCRIÇÃO ESPERADO MÉTODO URL [TOKEN] [JSON]
check() {
  local description=$1 expected=$2 method=$3 url=$4 token=${5:-} body=${6:-}
  local args=(-s -o "$TMP" -w '%{http_code}' -X "$method" "$url")
  [[ -n $token ]] && args+=(-H "Authorization: Bearer $token")
  [[ -n $body ]] && args+=(-H 'Content-Type: application/json' -d "$body")
  local status
  status="$(curl "${args[@]}")"
  BODY="$(cat "$TMP")"
  if [[ " $expected " == *" $status "* ]]; then
    PASS=$((PASS + 1))
    printf '  ✅ %-58s %s\n' "$description" "$status"
  else
    FAIL=$((FAIL + 1))
    printf '  ❌ %-58s esperado %s, recebido %s\n      %s\n' "$description" "$expected" "$status" "${BODY:0:300}"
  fi
}

section() { printf '\n\033[1m%s\033[0m\n' "$1"; }

S="$(date +%s)"
register_body() { echo "{\"name\":\"$1\",\"email\":\"$2\",\"password\":\"password123\",\"nativeLanguage\":\"$3\"}"; }

# ---------------------------------------------------------------------
section "1. Saúde e rotas públicas"
check "health" 200 GET "$BASE/actuator/health"
check "lista de línguas (pública)" 200 GET "$API/languages"
check "rota protegida sem token → 401" 401 GET "$API/users/me"

# ---------------------------------------------------------------------
section "2. Autenticação"
check "registo Ana (pt-PT)" 201 POST "$API/auth/register" "" "$(register_body Ana "ana-$S@smoke.dev" pt-PT)"
ANA_TOKEN="$(echo "$BODY" | jq -r .accessToken)"; ANA_ID="$(echo "$BODY" | jq -r .user.id)"
check "registo Ben (en-US)" 201 POST "$API/auth/register" "" "$(register_body Ben "ben-$S@smoke.dev" en-US)"
BEN_TOKEN="$(echo "$BODY" | jq -r .accessToken)"; BEN_ID="$(echo "$BODY" | jq -r .user.id)"
check "registo Eve (fr-FR)" 201 POST "$API/auth/register" "" "$(register_body Eve "eve-$S@smoke.dev" fr-FR)"
EVE_TOKEN="$(echo "$BODY" | jq -r .accessToken)"
check "email duplicado → 409" 409 POST "$API/auth/register" "" "$(register_body Ana "ana-$S@smoke.dev" pt-PT)"
check "password fraca → 400" 400 POST "$API/auth/register" "" '{"name":"X","email":"x@smoke.dev","password":"123","nativeLanguage":"pt-PT"}'
check "login com password errada → 401" 401 POST "$API/auth/login" "" "{\"email\":\"ana-$S@smoke.dev\",\"password\":\"errada123\"}"
check "login correto" 200 POST "$API/auth/login" "" "{\"email\":\"ana-$S@smoke.dev\",\"password\":\"password123\"}"
OLD_REFRESH="$(echo "$BODY" | jq -r .refreshToken)"
check "refresh (rotação)" 200 POST "$API/auth/refresh" "" "{\"refreshToken\":\"$OLD_REFRESH\"}"
check "reutilizar refresh antigo → 401" 401 POST "$API/auth/refresh" "" "{\"refreshToken\":\"$OLD_REFRESH\"}"
check "o meu perfil" 200 GET "$API/users/me" "$ANA_TOKEN"

# ---------------------------------------------------------------------
section "3. Utilizador"
check "editar perfil" 200 PATCH "$API/users/me" "$ANA_TOKEN" '{"name":"Ana Smoke"}'
check "definições (com consentimento de localização)" 200 PUT "$API/users/me/settings" "$ANA_TOKEN" \
  '{"voiceType":"FEMALE","themeMode":"SYSTEM","autoPlayTts":true,"locationConsent":true,"contextAwareTranslation":true}'
check "pesquisar pessoas" 200 GET "$API/users/search?q=Ben" "$ANA_TOKEN"
check "língua inválida → 400" 400 PATCH "$API/users/me" "$ANA_TOKEN" '{"nativeLanguage":"klingon"}'

# ---------------------------------------------------------------------
section "4. Conversas"
check "criar conversa remota com localização" 201 POST "$API/conversations/remote" "$ANA_TOKEN" \
  "{\"inviteeId\":\"$BEN_ID\",\"location\":{\"latitude\":38.7223,\"longitude\":-9.1393}}"
CONV="$(echo "$BODY" | jq -r .id)"
check "criar outra vez → devolve a mesma (200)" 200 POST "$API/conversations/remote" "$ANA_TOKEN" "{\"inviteeId\":\"$BEN_ID\"}"
check "conversa consigo próprio → 400" 400 POST "$API/conversations/remote" "$ANA_TOKEN" "{\"inviteeId\":\"$ANA_ID\"}"
check "detalhe da conversa (Ben)" 200 GET "$API/conversations/$CONV" "$BEN_TOKEN"
check "Eve não participa → 404" 404 GET "$API/conversations/$CONV" "$EVE_TOKEN"

# ---------------------------------------------------------------------
section "5. Mensagens e tradução"
check "Ana envia texto" 201 POST "$API/conversations/$CONV/messages" "$ANA_TOKEN" '{"text":"Onde fica a estação de comboios?"}'
echo "      tradução: $(echo "$BODY" | jq -r '.translatedText + "  (fornecedor: " + .translationProvider + ")"')"
check "Eve tenta enviar → 404" 404 POST "$API/conversations/$CONV/messages" "$EVE_TOKEN" '{"text":"intrusa"}'
check "mensagem vazia → 400" 400 POST "$API/conversations/$CONV/messages" "$ANA_TOKEN" '{"text":"   "}'
check "Ben lista mensagens" 200 GET "$API/conversations/$CONV/messages?limit=10" "$BEN_TOKEN"
check "lista de conversas do Ben (não lidas)" 200 GET "$API/conversations" "$BEN_TOKEN"
echo "      não lidas: $(echo "$BODY" | jq -r '.content[0].unreadCount')"
check "Ben marca como lida" 204 POST "$API/conversations/$CONV/read" "$BEN_TOKEN"
check "pesquisa full-text (Ana)" 200 GET "$API/messages/search?q=esta%C3%A7%C3%A3o" "$ANA_TOKEN"
check "histórico: só remotas" 200 GET "$API/conversations?type=REMOTE" "$ANA_TOKEN"
echo "      mensagens na conversa: $(echo "$BODY" | jq -r '.content[0].messageCount')"
check "histórico: pesquisar por língua (inglês)" 200 GET "$API/conversations?q=ingl%C3%AAs" "$ANA_TOKEN"
echo "      encontradas: $(echo "$BODY" | jq -r '.totalElements')"
echo "      resultados: $(echo "$BODY" | jq length)"
check "tradução avulsa" 200 POST "$API/translate" "$ANA_TOKEN" '{"text":"Bom dia","target":"en-US"}'

# ---------------------------------------------------------------------
section "6. Voz"
# WAV mínimo (cabeçalho de 44 bytes, sem som) — chega para o STT mock.
printf 'RIFF\x24\x00\x00\x00WAVEfmt \x10\x00\x00\x00\x01\x00\x01\x00\x80\x3e\x00\x00\x00\x7d\x00\x00\x02\x00\x10\x00data\x00\x00\x00\x00' > "$TMP.wav"
status="$(curl -s -o "$TMP" -w '%{http_code}' -X POST "$API/conversations/$CONV/messages/audio" \
  -H "Authorization: Bearer $ANA_TOKEN" -F "file=@$TMP.wav;type=audio/wav")"
if [[ $status == 201 ]]; then PASS=$((PASS + 1)); printf '  ✅ %-58s %s\n' "mensagem de voz (WAV)" "$status"
  echo "      transcrição: $(jq -r .originalText "$TMP")"
else FAIL=$((FAIL + 1)); printf '  ❌ %-58s recebido %s\n      %s\n' "mensagem de voz (WAV)" "$status" "$(head -c 300 "$TMP")"; fi
echo "isto não é áudio" > "$TMP.wav"
status="$(curl -s -o "$TMP" -w '%{http_code}' -X POST "$API/conversations/$CONV/messages/audio" \
  -H "Authorization: Bearer $ANA_TOKEN" -F "file=@$TMP.wav;type=audio/wav")"
if [[ $status == 400 ]]; then PASS=$((PASS + 1)); printf '  ✅ %-58s %s\n' "ficheiro falso → 400" "$status"
else FAIL=$((FAIL + 1)); printf '  ❌ %-58s esperado 400, recebido %s\n' "ficheiro falso → 400" "$status"; fi

# ---------------------------------------------------------------------
section "7. Cara-a-cara"
check "criar conversa cara-a-cara" 201 POST "$API/conversations/face-to-face" "$ANA_TOKEN" '{"guestName":"Taxista","guestLanguage":"es-ES"}'
F2F="$(echo "$BODY" | jq -r .id)"
GUEST="$(echo "$BODY" | jq -r '.participants[] | select(.guest) | .id')"
check "enviar sem dizer quem fala → 400" 400 POST "$API/conversations/$F2F/messages" "$ANA_TOKEN" '{"text":"Hola"}'
check "convidado fala espanhol" 201 POST "$API/conversations/$F2F/messages" "$ANA_TOKEN" "{\"text\":\"¿A dónde vamos?\",\"speakerParticipantId\":\"$GUEST\"}"
echo "      $(echo "$BODY" | jq -r '.originalLanguage + " → " + .targetLanguage + ": " + .translatedText')"
check "convidado afinal fala francês" 200 PATCH "$API/conversations/$F2F/participants/$GUEST" "$ANA_TOKEN" '{"language":"fr-FR"}'

# ---------------------------------------------------------------------
section "8. Mapa"
check "clusters na área de Lisboa" 200 GET "$API/map/clusters?minLat=30&minLng=-20&maxLat=50&maxLng=10&zoom=5" "$ANA_TOKEN"
echo "      clusters: $(echo "$BODY" | jq length)"
check "conversas de uma zona (cartão do mapa)" 200 GET "$API/map/conversations?minLat=38&minLng=-10&maxLat=39.5&maxLng=-8" "$ANA_TOKEN"
check "conversas num raio de 10 km" 200 GET "$API/map/nearby?lat=38.72&lng=-9.14&radiusKm=10" "$ANA_TOKEN"
check "estatísticas" 200 GET "$API/map/stats" "$ANA_TOKEN"

# ---------------------------------------------------------------------
section "9. Agente (200 se AGENT_ENABLED=true, 503 se desligado)"
check "estado do agente" 200 GET "$API/agent/status" "$ANA_TOKEN"
MSG="$(curl -s "$API/conversations/$CONV/messages?limit=1" -H "Authorization: Bearer $BEN_TOKEN" | jq -r '.items[0].id')"
check "explicar mensagem" "200 503" POST "$API/messages/$MSG/explanation" "$BEN_TOKEN"
check "sugestões de resposta" "200 503" GET "$API/conversations/$CONV/suggestions" "$BEN_TOKEN"

# ---------------------------------------------------------------------
section "10. Notificações, fim de conversa e permissões"
check "registar dispositivo para push" 204 POST "$API/devices" "$BEN_TOKEN" '{"token":"token-de-teste-'"$S"'","platform":"ANDROID"}'
check "Ben não pode apagar (não criou) → 403" 403 DELETE "$API/conversations/$CONV" "$BEN_TOKEN"
check "Ben termina a conversa" 200 POST "$API/conversations/$CONV/end" "$BEN_TOKEN"
check "enviar depois de terminar → 409" 409 POST "$API/conversations/$CONV/messages" "$ANA_TOKEN" '{"text":"Ainda aí?"}'
check "rota de admin com utilizador normal → 403" 403 GET "$API/admin/users" "$ANA_TOKEN"

# ---------------------------------------------------------------------
section "11. RGPD"
check "exportar dados" 200 GET "$API/users/me/export" "$ANA_TOKEN"
check "Eve apaga a conta" 204 DELETE "$API/users/me" "$EVE_TOKEN"
check "Eve já não consegue entrar → 401" 401 POST "$API/auth/login" "" "{\"email\":\"eve-$S@smoke.dev\",\"password\":\"password123\"}"

# ---------------------------------------------------------------------
section "12. Observabilidade"
check "métricas Prometheus" 200 GET "$BASE/actuator/prometheus"
echo "      métricas languify: $(echo "$BODY" | grep -c '^languify_')"

printf '\n\033[1mResultado: %d ✅  %d ❌\033[0m\n' "$PASS" "$FAIL"
[[ $FAIL -eq 0 ]]
