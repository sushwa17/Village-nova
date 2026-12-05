// VillageNova Week 23 Grafana k6 Load Test Script (Team B — 2,000 Concurrent VUs)
// Usage: k6 run -e BASE_URL=http://127.0.0.1:8000 backend/loadtests/k6_staging_load.js

import http from "k6/http";
import { check, sleep } from "k6";

const BASE_URL = __ENV.BASE_URL || "http://127.0.0.1:8000";

export const options = {
  stages: [
    { duration: "20s", target: 400 },
    { duration: "40s", target: 2000 },
    { duration: "30s", target: 2000 },
    { duration: "15s", target: 0 },
  ],
  thresholds: {
    http_req_failed: ["rate<0.01"], // < 1% errors across 2,000 concurrent VUs
    http_req_duration: ["p(95)<500"], // p95 response latency < 500 ms
  },
};

const QUERIES = [
  "What should I do on my soybean farm today?",
  "Check PM-KISAN eligibility for 2 acre farmer",
  "Today mandi price for soybean near Vikarabad",
  "Vaccination schedule for Murrah buffalo",
  "Open Telangana post-matric scholarships",
];

export default function () {
  const headers = {
    Authorization: `Bearer dev-k6-resident-${__VU}`,
    "Content-Type": "application/json",
  };

  const homeRes = http.get(`${BASE_URL}/v1/home`, { headers });
  check(homeRes, { "home 200": (r) => r.status === 200 });

  const q = QUERIES[__VU % QUERIES.length];
  const askRes = http.post(`${BASE_URL}/v1/ask`, JSON.stringify({ message: q }), { headers });
  check(askRes, { "ask 200": (r) => r.status === 200 });

  const schemesRes = http.get(`${BASE_URL}/v1/schemes/recommended`, { headers });
  check(schemesRes, { "schemes 200": (r) => r.status === 200 });

  const villageRes = http.get(`${BASE_URL}/v1/village/updates`, { headers });
  check(villageRes, { "village 200": (r) => r.status === 200 });

  sleep(0.25);
}
