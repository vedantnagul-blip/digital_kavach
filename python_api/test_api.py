"""Unit tests for the FastAPI bridge helpers and routes."""
from __future__ import annotations

import importlib.util
import unittest
from dataclasses import dataclass
from typing import Any

from api import (
    MAX_SCAN_CHARS,
    create_app,
    execute_scan,
    validate_scan_inputs,
    verify_api_key,
)

HAS_FASTAPI = (
    importlib.util.find_spec("fastapi") is not None
    and importlib.util.find_spec("httpx") is not None
)


@dataclass
class _FakeResult:
    payload: dict[str, Any]

    def as_dict(self) -> dict[str, Any]:
        return self.payload


class _FakeEngine:
    def __init__(self) -> None:
        self.calls: list[tuple[str, str, str | None]] = []

    def scan(
        self,
        value: str,
        input_type: str = "auto",
        sender: str | None = None,
    ) -> _FakeResult:
        self.calls.append((value, input_type, sender))
        return _FakeResult(
            {
                "risk_score": 82.0,
                "verdict": "SCAM",
                "matched_indicators": [
                    {
                        "id": "pattern_kyc",
                        "group": "message_behaviour",
                        "severity": "strong",
                        "description": "KYC urgency + OTP request",
                        "source": "rules",
                        "confidence": 0.9,
                        "weight": 30.0,
                    }
                ],
                "explanation": "Verdict: SCAM.",
                "evidence_sources": ["rules"],
                "confidence": 0.85,
                "recommended_action": "Call 1930.",
                "dimensions": {
                    "message_content_risk": 82.0,
                    "domain_reputation_risk": 0.0,
                    "sender_authenticity_risk": 0.0,
                    "verified_threat_intelligence": 0.0,
                },
                "sender_authenticity": "not_applicable",
                "input_type": input_type,
                "model_version": "none",
            }
        )


class ApiHelperTests(unittest.TestCase):
    def test_verify_api_key(self) -> None:
        self.assertTrue(verify_api_key("", None))
        self.assertTrue(verify_api_key("", "anything"))
        self.assertFalse(verify_api_key("secret", None))
        self.assertFalse(verify_api_key("secret", "wrong"))
        self.assertTrue(verify_api_key("secret", "secret"))

    def test_validate_scan_inputs(self) -> None:
        self.assertEqual(
            validate_scan_inputs("hello", "auto", "  Bank  "),
            ("hello", "auto", "Bank"),
        )
        with self.assertRaises(ValueError):
            validate_scan_inputs("   ", "auto")
        with self.assertRaises(ValueError):
            validate_scan_inputs("x" * (MAX_SCAN_CHARS + 1), "message")
        with self.assertRaises(ValueError):
            validate_scan_inputs("hello", "unknown_type")

    def test_execute_scan_forwards_to_engine(self) -> None:
        engine = _FakeEngine()
        data = execute_scan(
            engine,
            value="upi://pay?pa=scam@ybl&am=5000",
            input_type="qr",
            sender="Unknown",
        )
        self.assertEqual(
            engine.calls,
            [("upi://pay?pa=scam@ybl&am=5000", "qr", "Unknown")],
        )
        self.assertEqual(data["verdict"], "SCAM")
        self.assertEqual(data["risk_score"], 82.0)


@unittest.skipUnless(HAS_FASTAPI, "fastapi + httpx not installed")
class FastApiRouteTests(unittest.TestCase):
    def test_health_and_authenticated_scan(self) -> None:
        from fastapi.testclient import TestClient

        engine = _FakeEngine()
        client = TestClient(create_app(engine=engine, api_key="secret"))

        health = client.get("/health")
        self.assertEqual(health.status_code, 200)
        self.assertTrue(health.json()["ok"])
        self.assertTrue(health.json()["auth_enabled"])

        unauth = client.post("/v1/scan", json={"value": "test", "type": "message"})
        self.assertEqual(unauth.status_code, 401)

        ok = client.post(
            "/v1/scan",
            headers={"x-api-key": "secret"},
            json={"value": "Share your OTP now", "type": "message", "sender": "VK-FAKE"},
        )
        self.assertEqual(ok.status_code, 200)
        self.assertEqual(ok.json()["verdict"], "SCAM")
        self.assertEqual(
            engine.calls,
            [("Share your OTP now", "message", "VK-FAKE")],
        )


if __name__ == "__main__":
    unittest.main()
