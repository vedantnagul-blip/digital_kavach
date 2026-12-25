"""Deterministic parity corpus tests (desktop baseline for Phase 09).

NOTE: This suite validates *functional parity* (identical verdicts, scores,
confidence, dimensions, and indicator IDs across runtimes). It is NOT an
independent real-world scam-detection accuracy benchmark.
"""
from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

PKG_ROOT = Path(__file__).resolve().parents[1]
if str(PKG_ROOT) not in sys.path:
    sys.path.insert(0, str(PKG_ROOT))

from mobile_bridge import MobileDetectionAdapter

CORPUS_PATH = Path(__file__).resolve().parent / "parity_corpus.json"
GOLDEN_PATH = Path(__file__).resolve().parent / "parity_golden_desktop.json"


def _normalize_entry(resp_dict: dict) -> dict:
    result = resp_dict.get("result") or {}
    return {
        "status": resp_dict["status"],
        "verdict": result.get("verdict"),
        "risk_score": result.get("risk_score"),
        "confidence": result.get("confidence"),
        "dimensions": result.get("dimensions"),
        "indicator_ids": sorted(
            ind.get("id", "")
            for ind in result.get("matched_indicators", [])
            if isinstance(ind, dict)
        ),
    }


class ParityCorpusTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.adapter = MobileDetectionAdapter(log_predictions=False)
        cls.adapter.initialize()
        cls.corpus = json.loads(CORPUS_PATH.read_text(encoding="utf-8"))

    @classmethod
    def tearDownClass(cls) -> None:
        cls.adapter.shutdown()

    def test_corpus_matches_desktop_golden_baseline(self) -> None:
        self.assertGreaterEqual(len(self.corpus), 60)
        self.assertTrue(GOLDEN_PATH.is_file(), "Run parity golden generator first")
        golden = json.loads(GOLDEN_PATH.read_text(encoding="utf-8"))

        for case in self.corpus:
            case_id = case["id"]
            with self.subTest(case_id=case_id):
                resp = self.adapter.scan({
                    "request_id": case_id,
                    "type": case["type"],
                    "value": case["value"],
                    "sender": case.get("sender"),
                }).as_dict()
                actual = _normalize_entry(resp)
                self.assertEqual(actual, golden[case_id])


if __name__ == "__main__":
    unittest.main()
