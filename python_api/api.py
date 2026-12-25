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
import hmac
import logging
import os
import sys
from pathlib import Path
from typing import Any, Literal, Optional, Protocol, Tuple

log = logging.getLogger("digital_kavach.api")

ScanType = Literal["auto", "url", "message", "qr"]
MAX_SCAN_CHARS = 50_000
MAX_SENDER_CHARS = 256
VALID_SCAN_TYPES = frozenset({"auto", "url", "message", "qr"})


class _ResultLike(Protocol):
    def as_dict(self) -> dict[str, Any]: ...


class _EngineLike(Protocol):
    def scan(
        self,
        value: str,
        input_type: str = "auto",
        sender: Optional[str] = None,
    ) -> _ResultLike: ...


def _resolve_python_root() -> Optional[Path]:
    configured_root = os.getenv("KAVACH_PYTHON_ROOT", "").strip()
    if not configured_root:
        return None
    return Path(configured_root).expanduser().resolve()


def _ensure_python_repo_on_path() -> Optional[Path]:
    root_path = _resolve_python_root()
    if root_path is not None and str(root_path) not in sys.path:
        sys.path.insert(0, str(root_path))
    return root_path


def _load_default_engine() -> _EngineLike:
    root_path = _ensure_python_repo_on_path()
    try:
        from detection.risk_engine import RiskEngine  # type: ignore[import-not-found]
    except ImportError as exc:
        raise RuntimeError(
            f"Could not import detection.risk_engine "
            f"(KAVACH_PYTHON_ROOT={str(root_path) if root_path else '<unset>'}). "
            f"Original error: {exc}"
        ) from exc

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
) -> Tuple[str, str, Optional[str]]:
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

    active_key = (
        os.getenv("KAVACH_API_KEY", "").strip()
        if api_key is None
        else api_key.strip()
    )
    state: dict[str, Optional[_EngineLike]] = {"engine": engine}

    def get_engine() -> _EngineLike:
        if state["engine"] is None:
            state["engine"] = _load_default_engine()
        return state["engine"]

    class ScanPayload(BaseModel):
        value: str = Field(..., min_length=1, max_length=MAX_SCAN_CHARS)
        type: ScanType = "auto"
        sender: Optional[str] = Field(default=None, max_length=MAX_SENDER_CHARS)

    app = FastAPI(title="Digital Kavach Detection API", version="0.1.1")

    @app.get("/health")
    def health() -> dict[str, Any]:
        root_path = _resolve_python_root()
        return {
            "ok": True,
            "engine_loaded": state["engine"] is not None,
            "auth_enabled": bool(active_key),
            "python_root": str(root_path) if root_path else None,
            "python_root_exists": root_path.exists() if root_path else False,
        }

    @app.post("/v1/scan")
    def scan(
        payload: ScanPayload,
        x_api_key: Optional[str] = Header(default=None),
    ) -> dict[str, Any]:
        if not verify_api_key(active_key, x_api_key):
            raise HTTPException(status_code=401, detail="Invalid API key")
        try:
            current_engine = get_engine()
        except Exception as exc:
            log.exception("Failed to initialize Digital Kavach RiskEngine")
            raise HTTPException(
                status_code=503,
                detail=f"Engine initialization failed: {type(exc).__name__}: {exc}",
            ) from exc
        try:
            return execute_scan(
                current_engine,
                value=payload.value,
                input_type=payload.type,
                sender=payload.sender,
            )
        except ValueError as exc:
            raise HTTPException(status_code=400, detail=str(exc)) from exc
        except Exception as exc:
            log.exception("Digital Kavach scan failed")
            raise HTTPException(
                status_code=500,
                detail=f"Scan failed: {type(exc).__name__}",
            ) from exc

    return app


def _missing_fastapi_app(*_args: Any, **_kwargs: Any) -> Any:
    raise RuntimeError(
        "FastAPI is not installed in the active Python environment. "
        "Run: python -m pip install -r python_api/requirements-api.txt"
    )


try:
    import fastapi as _fastapi  # noqa: F401
except ImportError:  # pragma: no cover - allows importing pure helpers without FastAPI
    app = _missing_fastapi_app
else:
    app = create_app()
