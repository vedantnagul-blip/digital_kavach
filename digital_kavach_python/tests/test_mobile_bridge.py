"""Standalone desktop verification suite for `digital_kavach_python/`.

Tests the REAL RiskEngine, MessageDetector, URLDetector, DomainDetector,
ScamPatternEngine, ImportedRuleEngine, BrandImpersonation, and ThreatIndex
through `mobile_bridge.MobileDetectionAdapter`.

Runs on pure Python 3.11+ stdlib (`unittest`).
"""
from __future__ import annotations

import json
import sqlite3
import sys
import tempfile
import unittest
from pathlib import Path

PKG_ROOT = Path(__file__).resolve().parents[1]
if str(PKG_ROOT) not in sys.path:
    sys.path.insert(0, str(PKG_ROOT))

from mobile_bridge import SCHEMA_VERSION, MobileDetectionAdapter
from mobile_bridge.health import inspect_sqlite_db


class MobileBridgeTests(unittest.TestCase):
    def setUp(self) -> None:
        self.adapter = MobileDetectionAdapter(log_predictions=False)

    def tearDown(self) -> None:
        self.adapter.shutdown()

    def test_initialize_and_health_truthfulness(self) -> None:
        report = self.adapter.initialize()
        self.assertEqual(report["schema_version"], SCHEMA_VERSION)
        self.assertEqual(report["status"], "ready")
        self.assertTrue(report["runtime"]["engine_initialized"])
        self.assertTrue(report["runtime"]["offline_capable"])
        self.assertFalse(report["runtime"]["android_runtime_verified"])
        self.assertTrue(report["knowledge_base"]["ok"])
        self.assertEqual(len(report["knowledge_base"]["files"]), 5)
        for name, info in report["knowledge_base"]["files"].items():
            self.assertTrue(info["present"], name)
            self.assertTrue(info["valid_json"], name)
            self.assertEqual(len(info["sha256"]), 64, name)
        # No .joblib binaries exist in this package — must report honestly.
        self.assertFalse(report["models"]["ml_inference_enabled"])
        self.assertTrue(report["models"]["rules_only_mode"])

    def test_message_scan_kyc_otp_flags_non_safe(self) -> None:
        resp = self.adapter.scan({
            "request_id": "req-msg-1",
            "type": "message",
            "value": "Your KYC will expire today. Click the link and share your OTP immediately.",
        })
        self.assertEqual(resp.schema_version, SCHEMA_VERSION)
        self.assertEqual(resp.request_id, "req-msg-1")
        self.assertEqual(resp.status, "ok")
        self.assertIsNone(resp.error)
        assert resp.result is not None
        self.assertIn(resp.result["verdict"], {"SUSPICIOUS", "SCAM"})
        self.assertGreater(resp.result["risk_score"], 0.0)
        self.assertEqual(resp.result["input_type"], "message")
        self.assertIn("matched_indicators", resp.result)
        self.assertIn("dimensions", resp.result)
        self.assertIn("recommended_action", resp.result)

    def test_unicode_hindi_marathi_messages(self) -> None:
        samples = [
            "आपका बैंक खाता बंद हो जाएगा। तुरंत KYC अपडेट करें और OTP साझा करें।",
            "तुमचे बँक खाते बंद होईल. कृपया OTP शेअर करा आणि लिंकवर क्लिक करा.",
        ]
        for text in samples:
            resp = self.adapter.scan({"type": "message", "value": text})
            self.assertEqual(resp.status, "ok")
            assert resp.result is not None
            self.assertIn(resp.result["verdict"], {"SAFE", "SUSPICIOUS", "SCAM", "UNVERIFIED"})
            # JSON round-trip preserves Devanagari cleanly.
            roundtrip = json.loads(resp.to_json())
            self.assertEqual(roundtrip["result"]["verdict"], resp.result["verdict"])

    def test_url_scan_unknown_returns_unverified_not_safe(self) -> None:
        resp = self.adapter.scan({
            "type": "url",
            "value": "https://totally-unknown-example-domain-99182.example/login",
        })
        self.assertEqual(resp.status, "ok")
        assert resp.result is not None
        self.assertIn(resp.result["verdict"], {"UNVERIFIED", "SUSPICIOUS", "SCAM"})
        self.assertNotEqual(resp.result["verdict"], "SAFE")

    def test_auto_scan_and_qr_upi_payload(self) -> None:
        auto_url = self.adapter.scan({
            "type": "auto",
            "value": "https://sbi-kyc-update-alert.example/verify",
        })
        self.assertEqual(auto_url.status, "ok")
        assert auto_url.result is not None
        self.assertEqual(auto_url.result["input_type"], "url")

        qr_upi = self.adapter.scan({
            "type": "qr",
            "value": "upi://pay?pa=merchant@ybl&pn=TestShop&am=250&cu=INR",
        })
        self.assertEqual(qr_upi.status, "ok")
        assert qr_upi.result is not None
        self.assertIn("verdict", qr_upi.result)
        self.assertIn("recommended_action", qr_upi.result)

    def test_domain_scan(self) -> None:
        resp = self.adapter.scan({"type": "domain", "value": "sbi-verify-login.example"})
        self.assertEqual(resp.status, "ok")
        assert resp.result is not None
        self.assertEqual(resp.result["input_type"], "domain")

    def test_invalid_inputs_never_return_safe(self) -> None:
        bad_requests = [
            {"type": "message", "value": "   "},
            {"type": "message", "value": 12345},
            {"type": "unsupported", "value": "hello"},
            {"type": "url", "value": "a" * 9000},
            {"type": "message", "value": "hi", "schema_version": "2.0.0"},
        ]
        for req in bad_requests:
            resp = self.adapter.scan(req)
            self.assertEqual(resp.status, "error")
            self.assertIsNone(resp.result)
            self.assertIsNotNone(resp.error)
            self.assertEqual(resp.error.code, "invalid_request")

        raw = json.loads(self.adapter.scan_json("{bad json"))
        self.assertEqual(raw["status"], "error")
        self.assertIsNone(raw["result"])
        self.assertEqual(raw["error"]["code"], "invalid_json")

    def test_missing_kb_reports_runtime_unavailable(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            bad = MobileDetectionAdapter(kb_dir=Path(tmp))
            health = bad.initialize()
            self.assertEqual(health["status"], "unavailable")
            resp = bad.scan({"type": "message", "value": "Test message"})
            self.assertEqual(resp.status, "runtime_unavailable")
            self.assertIsNone(resp.result)
            self.assertEqual(resp.error.code, "engine_unavailable")

    def test_sqlite_health_inspection(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            db = Path(tmp) / "test.db"
            con = sqlite3.connect(db)
            con.execute(
                "CREATE TABLE threat_indicators (id TEXT PRIMARY KEY, value TEXT)"
            )
            con.execute("INSERT INTO threat_indicators VALUES ('1', 'https://bad.example')")
            con.commit()
            con.close()

            info = inspect_sqlite_db(db)
            self.assertTrue(info["present"])
            self.assertEqual(info["integrity"], "ok")
            self.assertTrue(info["populated"])
            self.assertEqual(info["tables"]["threat_indicators"], 1)

    def test_security_negative_cases(self) -> None:
        from models.prediction import load_model

        # Path-traversal model names must be rejected.
        with self.assertRaises(ValueError):
            load_model("../secret")
        with self.assertRaises(ValueError):
            load_model("sub/model")

        # Tampered KB JSON must report unavailable, never SAFE.
        with tempfile.TemporaryDirectory() as tmp:
            kb = Path(tmp)
            for name in (
                "brand_domains.json",
                "verified_domains.json",
                "indian_scam_patterns.json",
                "scam_taxonomy.json",
                "imported_rules_v5_original.json",
            ):
                (kb / name).write_text("{corrupt-json", encoding="utf-8")
            bad = MobileDetectionAdapter(kb_dir=kb)
            self.assertEqual(bad.initialize()["status"], "unavailable")
            resp = bad.scan({"type": "message", "value": "hello"})
            self.assertEqual(resp.status, "runtime_unavailable")
            self.assertIsNone(resp.result)

        # Dangerous URI schemes must never crash or return SAFE.
        for uri in ("javascript:alert(1)", "file:///etc/passwd"):
            resp = self.adapter.scan({"type": "url", "value": uri})
            self.assertEqual(resp.status, "ok")
            assert resp.result is not None
            self.assertNotEqual(resp.result["verdict"], "SAFE")

        # Null-byte and 50k-character stress message must complete safely.
        stress = self.adapter.scan({"type": "message", "value": ("abc\x00def " * 6000)[:50_000]})
        self.assertEqual(stress.status, "ok")
        assert stress.result is not None
        self.assertIn(stress.result["verdict"], {"SAFE", "SUSPICIOUS", "SCAM", "UNVERIFIED"})

        # Injected engine exception must never become SAFE.
        class _BoomEngine:
            def scan(self, *_args, **_kwargs):
                raise RuntimeError("boom")

            def scan_domain(self, *_args, **_kwargs):
                raise RuntimeError("boom")

        boom_adapter = MobileDetectionAdapter()
        boom_adapter._engine = _BoomEngine()
        err_resp = boom_adapter.scan({"type": "message", "value": "test"})
        self.assertEqual(err_resp.status, "error")
        self.assertIsNone(err_resp.result)
        self.assertEqual(err_resp.error.code, "scan_failed")


if __name__ == "__main__":
    unittest.main()
