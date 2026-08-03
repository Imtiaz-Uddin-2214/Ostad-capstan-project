import http from 'k6/http';
import { check, sleep } from 'k6';
import { Trend } from 'k6/metrics';

// Point this at your Ingress/EC2 public IP, e.g. http://<EC2_PUBLIC_IP>
const BASE_URL = __ENV.BASE_URL || 'http://localhost';

const createLatency = new Trend('create_url_latency');
const redirectLatency = new Trend('redirect_latency');

// Simulates a normal-traffic baseline, then a sharp spike (the daily
// 12:00 PM rush), then a cool-down - to observe HPA scale-up/scale-down.
export const options = {
  stages: [
    { duration: '2m', target: 10 },   // normal morning traffic
    { duration: '1m', target: 10 },   // steady baseline
    { duration: '30s', target: 200 }, // sudden 12PM spike
    { duration: '3m', target: 200 },  // sustained peak load
    { duration: '1m', target: 20 },   // traffic recedes
    { duration: '2m', target: 20 },   // afternoon steady state
    { duration: '1m', target: 0 },    // wind down
  ],
  thresholds: {
    http_req_duration: ['p(95)<800'],
    http_req_failed: ['rate<0.05'],
  },
};

export default function () {
  // 1. Create a short URL via the Python dashboard
  const createRes = http.post(
    `${BASE_URL}/create`,
    { long_url: `https://example.com/page/${Math.floor(Math.random() * 100000)}` },
    { headers: { 'Content-Type': 'application/x-www-form-urlencoded' } }
  );
  createLatency.add(createRes.timings.duration);
  check(createRes, { 'create succeeded': (r) => r.status === 200 || r.status === 302 });

  sleep(1);

  // 2. Hit the analytics endpoint (dashboard polling behavior)
  const statsRes = http.get(`${BASE_URL}/api/stats`);
  check(statsRes, { 'stats succeeded': (r) => r.status === 200 });

  sleep(Math.random() * 2);
}
