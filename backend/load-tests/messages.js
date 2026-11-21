// =====================================================================
// Teste de carga com k6 (https://k6.io).
//
//   brew install k6
//   k6 run load-tests/messages.js                       (contra localhost:8080)
//   k6 run -e BASE_URL=https://api.exemplo.com load-tests/messages.js
//
// O que faz: cada utilizador virtual regista 2 contas, cria uma conversa e
// envia mensagens durante 1 minuto. No fim, o k6 mostra a latência p95.
// Põe o resultado no README: é uma métrica concreta para o CV.
//
// Nota: desliga o rate limit durante o teste (languify.rate-limit.enabled=false)
// ou vais medir o limitador em vez da API.
// =====================================================================
import http from 'k6/http';
import { check, sleep } from 'k6';

const BASE = __ENV.BASE_URL || 'http://localhost:8080';
const JSON_HEADERS = { 'Content-Type': 'application/json' };

export const options = {
  stages: [
    { duration: '15s', target: 20 },
    { duration: '45s', target: 50 },
    { duration: '10s', target: 0 },
  ],
  thresholds: {
    http_req_failed: ['rate<0.01'],
    'http_req_duration{name:send}': ['p(95)<500'],
  },
};

function register(prefix, lang) {
  const email = `${prefix}-${__VU}-${Date.now()}-${Math.random().toString(36).slice(2)}@load.test`;
  const res = http.post(
    `${BASE}/api/v1/auth/register`,
    JSON.stringify({ name: prefix, email, password: 'password123', nativeLanguage: lang }),
    { headers: JSON_HEADERS },
  );
  check(res, { 'registo 201': (r) => r.status === 201 });
  return res.json();
}

export default function () {
  // Cada utilizador virtual (VU) prepara as suas contas na primeira iteração.
  if (!globalThis.state) {
    const a = register('ana', 'pt-PT');
    const b = register('ben', 'en-US');
    const conv = http.post(
      `${BASE}/api/v1/conversations/remote`,
      JSON.stringify({ inviteeId: b.user.id }),
      { headers: { ...JSON_HEADERS, Authorization: `Bearer ${a.accessToken}` } },
    );
    globalThis.state = { token: a.accessToken, conversationId: conv.json('id') };
  }
  const { token, conversationId } = globalThis.state;

  const res = http.post(
    `${BASE}/api/v1/conversations/${conversationId}/messages`,
    JSON.stringify({ text: 'Olá! Quanto custa um bilhete para o centro?' }),
    { headers: { ...JSON_HEADERS, Authorization: `Bearer ${token}` }, tags: { name: 'send' } },
  );
  check(res, { 'mensagem 201': (r) => r.status === 201 });
  sleep(1);
}
