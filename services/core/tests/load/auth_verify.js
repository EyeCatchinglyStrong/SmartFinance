// k6 smoke load test for 005 auth/OTP flow (50 VUs, 2m, OTP_PROVIDER=fake) (005/T046, SC-005).
import http from 'k6/http';
import { check, sleep } from 'k6';

export const options = {
  vus: 50,
  duration: '2m',
  thresholds: {
    http_req_failed: ['rate<0.01'],
    http_req_duration: ['p(95)<400'],
  },
};

const BASE_URL = __ENV.BASE_URL || 'http://127.0.0.1:8080/api';
const TOKEN = __ENV.DEMO_SMOKE_TOKEN || 'demo-smoke';

export default function () {
  const vuId = String(__VU).padStart(4, '0');
  const phone = `+98912000${vuId}`;
  const headers = {
    'Content-Type': 'application/json',
    Authorization: `Bearer ${TOKEN}`,
  };

  const challengeRes = http.get(`${BASE_URL}/v1/auth/captcha`, { headers });
  check(challengeRes, {
    'captcha 200': (r) => r.status === 200,
  });

  const sendRes = http.post(
    `${BASE_URL}/v1/auth/otp/send`,
    JSON.stringify({ phone, channel: 'sms', captcha: 'k6-smoke-captcha' }),
    { headers },
  );
  check(sendRes, {
    'otp send 202 or 429': (r) => r.status === 202 || r.status === 429,
  });

  if (sendRes.status === 202) {
    const verifyRes = http.post(
      `${BASE_URL}/v1/auth/otp/verify`,
      JSON.stringify({ phone, code: '48213' }),
      { headers },
    );
    check(verifyRes, {
      'otp verify 200': (r) => r.status === 200,
    });
  }

  sleep(0.5);
}
