"""
VillageNova Week 23 Locust Load Test Suite (Team B — Staging Freeze).

Simulates 2,000 concurrent rural residents across Telangana/Andhra Gram Panchayats
exercising Home Dashboard, Ask VillageNova AI Orchestrator (with semantic caching),
Schemes Eligibility Engine, My Village Notices, Education Hub, and Voice APIs.

Usage:
    locust -f backend/loadtests/locustfile.py --host=http://127.0.0.1:8000 \
        --users 2000 --spawn-rate 100 --run-time 2m --headless
"""

import random
from locust import HttpUser, between, task


SAMPLE_QUERIES = [
    "What should I do on my soybean farm today?",
    "Check PM-KISAN and Rythu Bharosa eligibility",
    "What is the Vikarabad mandi soybean price today?",
    "Give vaccination reminder schedule for my buffalo",
    "Which Telangana scholarships are open for BSc agriculture students?",
    "Will it rain tonight in Ananthagiri mandal?",
]


class RuralResidentUser(HttpUser):
    wait_time = between(0.2, 1.0)
    weight = 9

    def on_start(self) -> None:
        self.resident_num = random.randint(1, 2000)
        self.headers = {
            "Authorization": f"Bearer dev-load-resident-{self.resident_num:04d}",
            "Content-Type": "application/json",
        }

    @task(3)
    def get_home_dashboard(self) -> None:
        self.client.get("/v1/home", headers=self.headers, name="/v1/home")

    @task(4)
    def ask_villagenova(self) -> None:
        query = random.choice(SAMPLE_QUERIES)
        self.client.post(
            "/v1/ask",
            json={"message": query},
            headers=self.headers,
            name="/v1/ask",
        )

    @task(2)
    def get_recommended_schemes(self) -> None:
        self.client.get(
            "/v1/schemes/recommended",
            headers=self.headers,
            name="/v1/schemes/recommended",
        )

    @task(2)
    def get_village_updates(self) -> None:
        self.client.get(
            "/v1/village/updates",
            headers=self.headers,
            name="/v1/village/updates",
        )

    @task(1)
    def get_health(self) -> None:
        self.client.get("/v1/health", name="/v1/health")


class PanchayatSupervisorUser(HttpUser):
    wait_time = between(1.0, 2.5)
    weight = 1

    def on_start(self) -> None:
        self.headers = {
            "Authorization": "Bearer dev-load-supervisor",
            "Content-Type": "application/json",
        }

    @task(2)
    def check_admin_overview(self) -> None:
        self.client.get("/v1/admin/overview", headers=self.headers, name="/v1/admin/overview")

    @task(1)
    def check_db_index_audit(self) -> None:
        self.client.get(
            "/v1/admin/db-index-audit",
            headers=self.headers,
            name="/v1/admin/db-index-audit",
        )
