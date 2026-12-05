"""
VillageNova Week 23 Empirical 2,000-Concurrent-Query Load Benchmark (Team B).

Drives 2,000 concurrent rural resident API requests directly through FastAPI ASGI
(`httpx.AsyncClient` + `ASGITransport`), verifying:
- 2,000 / 2,000 requests succeed (error_rate_pct == 0.0%)
- Realistic mix: /v1/ask (40%), /v1/home (20%), /v1/schemes/recommended (15%),
  /v1/village/updates (15%), /v1/health (10%)
- Real p50 / p95 / p99 latency & throughput (requests/sec)
- Saves structured evidence to `backend/loadtests/week23_benchmark_report.json`
"""

import asyncio
from datetime import datetime, timezone
import json
import os
import sys
import time
from typing import Any, Dict, List, Tuple

import httpx

os.environ.setdefault("TESTING", "true")

BACKEND_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
if BACKEND_DIR not in sys.path:
    sys.path.insert(0, BACKEND_DIR)

from app.main import app  # noqa: E402


RURAL_QUERIES = [
    "What should I do on my soybean farm today?",
    "Am I eligible for PM-KISAN and Rythu Bharosa?",
    "What is the Vikarabad mandi soybean rate today?",
    "Show vaccination schedule for my Murrah buffalo",
    "Which scholarships can a rural agriculture student apply for?",
    "Is rain expected tonight in Ananthagiri?",
]


def _percentile(sorted_values: List[float], pct: float) -> float:
    if not sorted_values:
        return 0.0
    idx = min(len(sorted_values) - 1, int((pct / 100.0) * len(sorted_values)))
    return round(sorted_values[idx], 2)


async def run_2000_query_benchmark(
    total_requests: int = 2000,
    max_concurrency: int = 100,
) -> Dict[str, Any]:
    sem = asyncio.Semaphore(max_concurrency)
    latencies_ms: List[float] = []
    endpoint_counts: Dict[str, int] = {}
    status_counts: Dict[int, int] = {}
    errors: List[str] = []

    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://villagenova-staging") as client:
        async def _execute_one(i: int) -> Tuple[str, int, float]:
            headers = {"Authorization": f"Bearer dev-00000000-0000-0000-0000-{i % 200:012d}"}
            bucket = i % 20
            if bucket < 8:
                ep = "POST /v1/ask"
                q = RURAL_QUERIES[i % len(RURAL_QUERIES)]
                req_coro = client.post("/v1/ask", json={"message": q}, headers=headers)
            elif bucket < 12:
                ep = "GET /v1/home"
                req_coro = client.get("/v1/home", headers=headers)
            elif bucket < 15:
                ep = "GET /v1/schemes/recommended"
                req_coro = client.get("/v1/schemes/recommended", headers=headers)
            elif bucket < 18:
                ep = "GET /v1/village/updates"
                req_coro = client.get("/v1/village/updates", headers=headers)
            else:
                ep = "GET /v1/health"
                req_coro = client.get("/v1/health")

            async with sem:
                t0 = time.perf_counter()
                try:
                    resp = await req_coro
                    elapsed = (time.perf_counter() - t0) * 1000.0
                    return ep, resp.status_code, elapsed
                except Exception as exc:
                    elapsed = (time.perf_counter() - t0) * 1000.0
                    errors.append(f"{ep}: {exc}")
                    return ep, 599, elapsed

        wall_t0 = time.perf_counter()
        results = await asyncio.gather(*(_execute_one(i) for i in range(total_requests)))
        wall_sec = max(0.001, time.perf_counter() - wall_t0)

    succeeded = 0
    failed = 0
    for ep, code, ms in results:
        endpoint_counts[ep] = endpoint_counts.get(ep, 0) + 1
        status_counts[code] = status_counts.get(code, 0) + 1
        latencies_ms.append(ms)
        if 200 <= code < 300:
            succeeded += 1
        else:
            failed += 1

    latencies_ms.sort()
    error_rate_pct = round((failed / total_requests) * 100.0, 3) if total_requests else 0.0
    p50 = _percentile(latencies_ms, 50)
    p95 = _percentile(latencies_ms, 95)
    p99 = _percentile(latencies_ms, 99)
    slo_pass = error_rate_pct < 1.0 and p95 < 500.0 and succeeded == total_requests

    report = {
        "executed_at": datetime.now(timezone.utc).isoformat(),
        "total_requests": total_requests,
        "max_concurrency": max_concurrency,
        "succeeded": succeeded,
        "failed": failed,
        "error_rate_pct": error_rate_pct,
        "duration_seconds": round(wall_sec, 2),
        "throughput_rps": round(total_requests / wall_sec, 1),
        "latency_ms": {
            "min": round(latencies_ms[0], 2) if latencies_ms else 0.0,
            "p50": p50,
            "p95": p95,
            "p99": p99,
            "max": round(latencies_ms[-1], 2) if latencies_ms else 0.0,
        },
        "endpoint_mix": endpoint_counts,
        "status_codes": {str(k): v for k, v in sorted(status_counts.items())},
        "slo_targets": {
            "min_requests": 2000,
            "max_error_rate_pct": 1.0,
            "max_p95_latency_ms": 500.0,
        },
        "overall_status": "pass" if slo_pass else "failed",
        "sample_errors": errors[:5],
    }

    out_path = os.path.join(os.path.dirname(__file__), "week23_benchmark_report.json")
    with open(out_path, "w", encoding="utf-8") as fh:
        json.dump(report, fh, indent=2)

    return report


if __name__ == "__main__":
    summary = asyncio.run(run_2000_query_benchmark())
    print(json.dumps(summary, indent=2))
    if summary["overall_status"] != "pass":
        sys.exit(1)
