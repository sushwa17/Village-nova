"""
VillageNova Week 24 OWASP Security Headers & Edge-Case Request Timeout Middleware (Team B & D).

Protects rural 2G/3G mobile clients and web admin supervisors against:
1. Hanging upstream calls (enforces hard 15s request timeout -> structured JSON 504).
2. MIME sniffing, clickjacking, referrer leakage, and transport downgrade attacks
   via standard OWASP response headers.
"""

import asyncio
import json
from typing import Any, Callable

from starlette.types import ASGIApp, Message, Receive, Scope, Send


OWASP_SECURITY_HEADERS = [
    (b"x-content-type-options", b"nosniff"),
    (b"x-frame-options", b"DENY"),
    (b"referrer-policy", b"strict-origin-when-cross-origin"),
    (b"permissions-policy", b"camera=(self), microphone=(self), geolocation=(self)"),
    (b"x-xss-protection", b"1; mode=block"),
    (b"strict-transport-security", b"max-age=31536000; includeSubDomains"),
]


class SecurityAndTimeoutMiddleware:
    """Pure ASGI middleware enforcing OWASP headers and edge-case timeout protection."""

    def __init__(self, app: ASGIApp, timeout_seconds: float = 15.0) -> None:
        self.app = app
        self.timeout_seconds = timeout_seconds

    async def __call__(self, scope: Scope, receive: Receive, send: Send) -> None:
        if scope["type"] != "http":
            await self.app(scope, receive, send)
            return

        response_started = False

        async def send_with_security_headers(message: Message) -> None:
            nonlocal response_started
            if message["type"] == "http.response.start":
                response_started = True
                headers = list(message.get("headers", []))
                existing = {k.lower() for k, _ in headers}
                for k, v in OWASP_SECURITY_HEADERS:
                    if k not in existing:
                        headers.append((k, v))
                message = {**message, "headers": headers}
            await send(message)

        try:
            await asyncio.wait_for(
                self.app(scope, receive, send_with_security_headers),
                timeout=self.timeout_seconds,
            )
        except asyncio.TimeoutError:
            if not response_started:
                body = json.dumps(
                    {
                        "success": False,
                        "error": "request_timeout",
                        "message": (
                            "Request timed out on rural network edge. "
                            "Your action is safe to retry or queue offline."
                        ),
                        "timeout_seconds": self.timeout_seconds,
                    }
                ).encode("utf-8")
                headers: list[tuple[bytes, bytes]] = [
                    (b"content-type", b"application/json"),
                    (b"content-length", str(len(body)).encode("ascii")),
                    *OWASP_SECURITY_HEADERS,
                ]
                await send(
                    {
                        "type": "http.response.start",
                        "status": 504,
                        "headers": headers,
                    }
                )
                await send({"type": "http.response.body", "body": body})


def get_expected_security_header_names() -> list[str]:
    return [k.decode("ascii") for k, _ in OWASP_SECURITY_HEADERS]


# Re-export type hint reference for linters
_MiddlewareFactory = Callable[[ASGIApp], Any]
