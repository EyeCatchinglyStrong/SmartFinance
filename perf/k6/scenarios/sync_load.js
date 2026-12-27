import http from 'k6/http';
import { check, sleep } from 'k6';

const BASE_URL = __ENV.BASE_URL || 'http://127.0.0.1:8080';
const AUTH_TOKEN = __ENV.AUTH_TOKEN || '';
const DEVICE_ID = __ENV.DEVICE_ID || '01940000-0000-7000-8000-000000000111';
const ACCOUNT_ID = __ENV.ACCOUNT_ID || '01940000-0000-7000-8000-000000000121';
const VUS = Number(__ENV.VUS || 10);

export const options = {
  vus: VUS,
  duration: __ENV.DURATION || '1m',
  thresholds: {
    http_req_failed: ['rate<0.01'],
    'http_req_duration{endpoint:sync_push_500}': ['p(95)<500', 'p(99)<1000'],
    'http_req_duration{endpoint:sync_summary}': ['p(95)<150', 'p(99)<300'],
  },
};

function buildBatch(iter, vu) {
  const records = [];
  const now = new Date().toISOString();
  const vuHex = (vu & 0xffff).toString(16).padStart(4, '0');
  for (let i = 0; i < 500; i++) {
    const seqHex = ((iter * 500 + i) >>> 0).toString(16).padStart(8, '0');
    const suffix = `${vuHex}${seqHex}`;
    records.push({
      table: 'transactions',
      id: `01940000-0000-7000-b000-${suffix}`,
      version: 1,
      updated_at: now,
      device_id: DEVICE_ID,
      account_id: ACCOUNT_ID,
      occurred_at: now,
      amount_minor: 150000,
      currency: 'IRR',
      direction: 'debit',
      type: 'purchase',
      status: 'confirmed',
      source: 'sms',
    });
  }
  return JSON.stringify({ device_id: DEVICE_ID, records });
}

export default function () {
  const headers = { 'Content-Type': 'application/json' };
  if (AUTH_TOKEN) {
    headers.Authorization = `Bearer ${AUTH_TOKEN}`;
  }

  const pushRes = http.post(`${BASE_URL}/v1/sync/push`, buildBatch(__ITER, __VU), {
    headers,
    tags: { endpoint: 'sync_push_500' },
  });
  check(pushRes, { 'sync push 200': (r) => r.status === 200 });

  const sumRes = http.get(`${BASE_URL}/v1/sync/summary?from=140401&to=140412`, {
    headers,
    tags: { endpoint: 'sync_summary' },
  });
  check(sumRes, { 'sync summary 200': (r) => r.status === 200 });

  sleep(0.5);
}
