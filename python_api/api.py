"""FastAPI HTTP bridge for the Digital Kavach Python RiskEngine.

Run either:
  1. Copied into the root of `vedantnagul-blip/digital-kavach`:
       uvicorn api:app --host 0.0.0.0 --port 8000
  2. From this folder by pointing `KAVACH_PYTHON_ROOT` at your Python repo:
       KAVACH_PYTHON_ROOT=/path/to/digital-kavach uvicorn api:app --host 0.0.0.0 --port 8000

Environment variables:
  KAVACH_PYTHON_ROOT     Optional path to `vedantnagul-blip/digital-kavach`.
  KAVACH_API_KEY         Optional shared secret checked via `x-api-key` header.
  KAVACH_LOG_PREDICTIONS "true" to enable SQLite prediction logs (default: false).
"""
from __future__ import annotations

import hmac
import os
import sys
from pathlib import Path
from typing import Any, Literal, Optional, Protocol

ScanType = Literal["auto", "url", "message", "qr"]
MAX_SCAN_CHARS = 50_000
MAX_SENDER_CHARS = 256
VALID_SCAN_TYPES: frozenset[str] = frozenset({"auto", "url", "message", "qr"})


class _ResultLike(Protocol):
    def as_dict(self) -> dict[str, Any]: ...


class _EngineLike(Protocol):
    def scan(
        self,
        value: str,
        input_type: str = "auto",
        sender: str | None = None,
    ) -> _ResultLike: ...


def _ensure_python_repo_on_path() -> None:
    configured_root = os.getenv("KAVACH_PYTHON_ROOT", "").strip()
    if configured_root:
        root_path = Path(configured_root).expanduser().resolve()
        if str(root_path) not in sys.path:
            sys.path.insert(0, str(root_path))


def _load_default_engine() -> _EngineLike:
    _ensure_python_repo_on_path()
    from detection.risk_engine import RiskEngine  # type: ignore[import-not-found]

    log_predictions = os.getenv("KAVACH_LOG_PREDICTIONS", "false").lower() in {
        "1",
        "true",
        "yes",
    }
    return RiskEngine(log_predictions=log_predictions)


def verify_api_key(expected_key: str, provided_key: Optional[str]) -> bool:
    """Constant-time check for optional `x-api-key` header authentication."""
    if not expected_key:
        return True
    if not provided_key:
        return False
    return hmac.compare_digest(expected_key, provided_key)


def validate_scan_inputs(
    value: str,
    input_type: str,
    sender: Optional[str] = None,
) -> tuple[str, str, Optional[str]]:
    """Validate and bound untrusted scan inputs before calling RiskEngine."""
    if not isinstance(value, str) or not value.strip():
        raise ValueError("value must be a non-empty string")
    if len(value) > MAX_SCAN_CHARS:
        raise ValueError(f"value exceeds {MAX_SCAN_CHARS} characters")
    if input_type not in VALID_SCAN_TYPES:
        raise ValueError(f"unsupported scan type: {input_type}")
    cleaned_sender: Optional[str] = None
    if sender is not None:
        if not isinstance(sender, str):
            raise ValueError("sender must be a string")
        if len(sender) > MAX_SENDER_CHARS:
            raise ValueError(f"sender exceeds {MAX_SENDER_CHARS} characters")
        cleaned_sender = sender.strip() or None
    return value, input_type, cleaned_sender


def execute_scan(
    engine: _EngineLike,
    *,
    value: str,
    input_type: str = "auto",
    sender: Optional[str] = None,
) -> dict[str, Any]:
    """Run a validated scan against a RiskEngine-compatible instance."""
    checked_value, checked_type, checked_sender = validate_scan_inputs(
        value, input_type, sender
    )
    result = engine.scan(checked_value, input_type=checked_type, sender=checked_sender)
    return result.as_dict()


def create_app(
    engine: Optional[_EngineLike] = None,
    api_key: Optional[str] = None,
):
    """Build the FastAPI application (supports injecting a mock engine in tests)."""
    from fastapi import FastAPI, Header, HTTPException
    from pydantic import BaseModel, Field

    active_key = os.getenv("KAVACH_API_KEY", "").strip() if api_key is None else api_key.strip()
    state: dict[str, Optional[_EngineLike]] = {"engine": engine}

    def get_engine() -> _EngineLike:
        if state["engine"] is None:
            state["engine"] = _load_default_engine()
        return state["engine"]

    class ScanPayload(BaseModel):
        value: str = Field(..., min_length=1, max_length=MAX_SCAN_CHARS)
        type: ScanType = "auto"
        sender: Optional[str] = Field(default=None, max_length=MAX_SENDER_CHARS)

    app = FastAPI(title="Digital Kavach Detection API", version="0.1.0")

    @app.get("/health")
    def health() -> dict[str, Any]:
        return {
            "ok": True,
            "engine_loaded": state["engine"] is not None,
            "auth_enabled": bool(active_key),
        }

    @app.post("/v1/scan")
    def scan(
        payload: ScanPayload,
        x_api_key: Optional[str] = Header(default=None),
    ) -> dict[str, Any]:
        if not verify_api_key(active_key, x_api_key):
            raise HTTPException(status_code=401, detail="Invalid API key")
        try:
            return execute_scan(
                get_engine(),
                value=payload.value,
                input_type=payload.type,
                sender=payload.sender,
            )
        except ValueError as exc:
            raise HTTPException(status_code=400, detail=str(exc)) from exc

    return app


try:
    import fastapi as _fastapi  # noqa: F401
except ImportError:  # pragma: no cover - allows importing pure helpers without FastAPI
    app = None
else:
    app = create_app()
