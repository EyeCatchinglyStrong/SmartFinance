import http from 'k6/http';
import { check, sleep } from 'k6';

const BASE_URL = __ENV.BASE_URL || 'http://127.0.0.1:8080';
const SPACE_ID = __ENV.SPACE_ID || '01940000-0000-7000-8000-000000000010';
const AUTH_TOKEN = __ENV.AUTH_TOKEN || '';
const VUS = Number(__ENV.VUS || 20);

export const options = {
  vus: VUS,
  duration: __ENV.DURATION || '1m',
  thresholds: {
    http_req_failed: ['rate<0.01'],
    'http_req_duration{endpoint:space_detail}': ['p(95)<200', 'p(99)<400'],
    'http_req_duration{endpoint:space_expenses}': ['p(95)<200', 'p(99)<400'],
  },
};

export default function () {
  const params = AUTH_TOKEN
    ? { headers: { Authorization: `Bearer ${AUTH_TOKEN}` } }
    : {};

  const detail = http.get(`${BASE_URL}/v1/spaces/${SPACE_ID}`, {
    ...params,
    tags: { endpoint: 'space_detail' },
  });
  check(detail, { 'space detail 200': (r) => r.status === 200 });

  const expenses = http.get(`${BASE_URL}/v1/spaces/${SPACE_ID}/expenses?limit=50`, {
    ...params,
    tags: { endpoint: 'space_expenses' },
  });
  check(expenses, { 'space expenses 200': (r) => r.status === 200 });

  sleep(0.2);
}
