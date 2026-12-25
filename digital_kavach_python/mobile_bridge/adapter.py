"""Authoritative mobile adapter wrapping Digital Kavach's RiskEngine.

Responsibilities:
  - Lazy/explicit RiskEngine lifecycle management.
  - Strict request validation against the versioned contract (v1.0.0).
  - Dispatch to RiskEngine.scan() / RiskEngine.scan_domain().
  - Exact serialization of RiskResult.as_dict() without altering verdict,
    risk_score, or confidence.
  - Safe error envelopes: exceptions NEVER become a SAFE result.
"""
from __future__ import annotations

import json
import time
import uuid
from pathlib import Path
from typing import Any

from mobile_bridge.health import collect_health_report, inspect_knowledge_base
from mobile_bridge.schemas import (
    SCHEMA_VERSION,
    BridgeError,
    BridgeResponse,
    ScanRequestEnvelope,
)


class MobileDetectionAdapter:
    """Single entry point intended for Android/Kotlin (Chaquopy or IPC) and tests."""

    def __init__(
        self,
        *,
        log_predictions: bool = False,
        kb_dir: Path | None = None,
        models_dir: Path | None = None,
        db_path: Path | None = None,
    ) -> None:
        self._log_predictions = log_predictions
        self._kb_dir = kb_dir
        self._models_dir = models_dir
        self._db_path = db_path
        self._engine: Any | None = None
        self._init_error: str | None = None

    @property
    def is_initialized(self) -> bool:
        return self._engine is not None

    def initialize(self) -> dict[str, Any]:
        """Explicitly initialize RiskEngine and return the health report."""
        kb = inspect_knowledge_base(self._kb_dir)
        if not kb["ok"]:
            missing = [
                name for name, info in kb["files"].items() if not info["valid_json"]
            ]
            self._engine = None
            self._init_error = f"Missing or invalid knowledge-base files: {missing}"
            return self.health()

        try:
            from detection.risk_engine import RiskEngine

            self._engine = RiskEngine(log_predictions=self._log_predictions)
            self._init_error = None
        except Exception as exc:  # noqa: BLE001
            self._engine = None
            self._init_error = f"{type(exc).__name__}: {exc}"
        return self.health()

    def shutdown(self) -> None:
        """Release the active RiskEngine instance."""
        self._engine = None

    def health(self) -> dict[str, Any]:
        report = collect_health_report(
            engine_initialized=self._engine is not None,
            kb_dir=self._kb_dir,
            models_dir=self._models_dir,
            db_path=self._db_path,
        )
        if self._init_error:
            report["init_error"] = self._init_error
            report["status"] = "unavailable"
        return report

    def health_json(self) -> str:
        return json.dumps(self.health(), ensure_ascii=False)

    def scan(self, raw_request: dict[str, Any]) -> BridgeResponse:
        """Validate and execute a scan request against the real RiskEngine."""
        started = time.perf_counter()
        req_id = (
            raw_request.get("request_id")
            if isinstance(raw_request, dict) and isinstance(raw_request.get("request_id"), str)
            else str(uuid.uuid4())
        )

        try:
            envelope = ScanRequestEnvelope.from_mapping(raw_request)
            req_id = envelope.request_id
        except ValueError as exc:
            return BridgeResponse(
                schema_version=SCHEMA_VERSION,
                request_id=req_id,
                status="error",
                result=None,
                error=BridgeError(code="invalid_request", message=str(exc), retryable=False),
                duration_ms=(time.perf_counter() - started) * 1000.0,
            )

        if self._engine is None:
            self.initialize()
        if self._engine is None:
            return BridgeResponse(
                schema_version=SCHEMA_VERSION,
                request_id=req_id,
                status="runtime_unavailable",
                result=None,
                error=BridgeError(
                    code="engine_unavailable",
                    message=self._init_error or "Detection engine failed to initialize",
                    retryable=True,
                ),
                duration_ms=(time.perf_counter() - started) * 1000.0,
            )

        try:
            if envelope.input_type == "domain":
                risk_result = self._engine.scan_domain(envelope.value)
            else:
                risk_result = self._engine.scan(
                    envelope.value,
                    input_type=envelope.input_type,
                    sender=envelope.sender,
                )
            payload = risk_result.as_dict()
        except Exception as exc:  # noqa: BLE001 - never emit SAFE on error
            return BridgeResponse(
                schema_version=SCHEMA_VERSION,
                request_id=req_id,
                status="error",
                result=None,
                error=BridgeError(
                    code="scan_failed",
                    message=f"Detection engine error ({type(exc).__name__})",
                    retryable=False,
                ),
                duration_ms=(time.perf_counter() - started) * 1000.0,
            )

        has_error_signal = any(
            isinstance(ind, dict) and ind.get("id") == "ERROR_HANDLED"
            for ind in payload.get("matched_indicators", [])
        )
        status = "incomplete" if has_error_signal else "ok"
        error = (
            BridgeError(
                code="analysis_incomplete",
                message="Engine could not complete full analysis; verdict is unverified.",
                retryable=False,
            )
            if has_error_signal
            else None
        )

        return BridgeResponse(
            schema_version=SCHEMA_VERSION,
            request_id=req_id,
            status=status,
            result=payload,
            error=error,
            duration_ms=(time.perf_counter() - started) * 1000.0,
        )

    def scan_json(self, request_json: str) -> str:
        """String-in / string-out JSON entry point for Kotlin/Chaquopy bridges."""
        started = time.perf_counter()
        try:
            parsed = json.loads(request_json)
        except (TypeError, json.JSONDecodeError) as exc:
            return BridgeResponse(
                schema_version=SCHEMA_VERSION,
                request_id=str(uuid.uuid4()),
                status="error",
                result=None,
                error=BridgeError(
                    code="invalid_json",
                    message=f"Malformed request JSON ({type(exc).__name__})",
                    retryable=False,
                ),
                duration_ms=(time.perf_counter() - started) * 1000.0,
            ).to_json()
        return self.scan(parsed).to_json()
