import http from 'k6/http';
import { check, sleep } from 'k6';

const BASE_URL = __ENV.BASE_URL || 'http://127.0.0.1:8080';
const VUS = Number(__ENV.VUS || 50);

export const options = {
  vus: VUS,
  duration: __ENV.DURATION || '2m',
  thresholds: {
    http_req_failed: ['rate<0.01'],
    'http_req_duration{endpoint:catalog_templates}': ['p(95)<50', 'p(99)<120'],
    'http_req_duration{endpoint:catalog_taxonomy}': ['p(95)<50', 'p(99)<120'],
    'http_req_duration{endpoint:crypto_prices}': ['p(95)<150', 'p(99)<300'],
    'http_req_duration{endpoint:healthz}': ['p(95)<20'],
  },
};

export default function () {
  const r1 = http.get(`${BASE_URL}/v1/catalog/templates`, {
    tags: { endpoint: 'catalog_templates' },
  });
  check(r1, { 'templates 200/304': (r) => r.status === 200 || r.status === 304 });

  const r2 = http.get(`${BASE_URL}/v1/catalog/taxonomy`, {
    tags: { endpoint: 'catalog_taxonomy' },
  });
  check(r2, { 'taxonomy 200/304': (r) => r.status === 200 || r.status === 304 });

  const r3 = http.get(`${BASE_URL}/v1/crypto/prices`, {
    tags: { endpoint: 'crypto_prices' },
  });
  check(r3, { 'prices 200': (r) => r.status === 200 });

  const r4 = http.get(`${BASE_URL}/healthz`, {
    tags: { endpoint: 'healthz' },
  });
  check(r4, { 'healthz 200': (r) => r.status === 200 });

  sleep(0.2);
}
