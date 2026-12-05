"""
Vercel Serverless Python Entrypoint for VillageNova FastAPI Backend (`v1.0.0-live`).

Routes all `/v1/*` API traffic (Home, Ask VillageNova AI, Villages, Schemes,
Livestock, Education, Voice, Offline Sync, and Supervisor Admin CMS) directly
through the production FastAPI ASGI application on Vercel.
"""

import os
import sys

_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
_BACKEND = os.path.join(_ROOT, "backend")
if _BACKEND not in sys.path:
    sys.path.insert(0, _BACKEND)

from app.main import app  # noqa: E402, F401
