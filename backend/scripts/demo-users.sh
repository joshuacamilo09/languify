#!/usr/bin/env bash
# =====================================================================
# demo-users.sh — prepara uma sessão de testes manuais no terminal.
#
# USO (com "source", para as variáveis ficarem no teu terminal):
#     source scripts/demo-users.sh
#
# Cria 2 utilizadores novos (Ana pt-PT e Ben en-US), uma conversa entre eles
# e deixa estas variáveis prontas a usar nos comandos curl do guia:
#     $API  $ANA_TOKEN  $ANA_ID  $BEN_TOKEN  $BEN_ID  $CONV
#
# Requer: a API a correr (./mvnw spring-boot:run) e o jq (brew install jq).
# =====================================================================

export API="${API_URL:-http://localhost:8080}/api/v1"
_suffix="$(date +%s)"

_register() { # nome língua → imprime o JSON da resposta
  curl -s -X POST "$API/auth/register" -H 'Content-Type: application/json' \
    -d "{\"name\":\"$1\",\"email\":\"$(echo "$1" | tr '[:upper:]' '[:lower:]')-$_suffix@demo.dev\",\"password\":\"password123\",\"nativeLanguage\":\"$2\"}"
}

if ! command -v jq >/dev/null; then
  echo "❌ Falta o jq: brew install jq"; return 1 2>/dev/null || exit 1
fi

_ana="$(_register Ana pt-PT)"
_ben="$(_register Ben en-US)"
export ANA_TOKEN="$(echo "$_ana" | jq -r .accessToken)"
export ANA_REFRESH="$(echo "$_ana" | jq -r .refreshToken)"
export ANA_ID="$(echo "$_ana" | jq -r .user.id)"
export ANA_EMAIL="$(echo "$_ana" | jq -r .user.email)"
export BEN_TOKEN="$(echo "$_ben" | jq -r .accessToken)"
export BEN_ID="$(echo "$_ben" | jq -r .user.id)"

if [[ "$ANA_TOKEN" == "null" || -z "$ANA_TOKEN" ]]; then
  echo "❌ Não foi possível registar. A API está a correr? Resposta: $_ana"
  return 1 2>/dev/null || exit 1
fi

export CONV="$(curl -s -X POST "$API/conversations/remote" \
  -H "Authorization: Bearer $ANA_TOKEN" -H 'Content-Type: application/json' \
  -d "{\"inviteeId\":\"$BEN_ID\"}" | jq -r .id)"

echo "✅ Sessão pronta"
echo "   Ana  $ANA_EMAIL  (pt-PT)  id=$ANA_ID"
echo "   Ben  (en-US)            id=$BEN_ID"
echo "   Conversa Ana↔Ben        CONV=$CONV"
echo "   Os access tokens duram 15 min: volta a fazer 'source scripts/demo-users.sh' quando expirarem."
