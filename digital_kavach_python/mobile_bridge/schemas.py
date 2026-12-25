"""Versioned JSON contract schemas for the Python <-> Flutter/Android bridge.

Contract version: 1.0.0
See: docs/architecture/python_flutter_contract.md
"""
from __future__ import annotations

import json
import uuid
from dataclasses import asdict, dataclass
from typing import Any, Literal

SCHEMA_VERSION = "1.0.0"

ScanType = Literal["auto", "message", "url", "qr", "domain"]
SUPPORTED_SCAN_TYPES: frozenset[str] = frozenset(
    {"auto", "message", "url", "qr", "domain"}
)

ResponseStatus = Literal["ok", "incomplete", "runtime_unavailable", "error"]

MAX_MESSAGE_CHARS = 50_000
MAX_URL_CHARS = 8_192
MAX_QR_CHARS = 50_000
MAX_DOMAIN_CHARS = 255
MAX_SENDER_CHARS = 256
MAX_REQUEST_ID_CHARS = 128

LIMIT_BY_TYPE: dict[str, int] = {
    "auto": MAX_QR_CHARS,
    "message": MAX_MESSAGE_CHARS,
    "url": MAX_URL_CHARS,
    "qr": MAX_QR_CHARS,
    "domain": MAX_DOMAIN_CHARS,
}


@dataclass(frozen=True)
class BridgeError:
    code: str
    message: str
    retryable: bool = False

    def as_dict(self) -> dict[str, Any]:
        return asdict(self)


@dataclass(frozen=True)
class ScanRequestEnvelope:
    value: str
    input_type: str = "auto"
    sender: str | None = None
    request_id: str = ""
    schema_version: str = SCHEMA_VERSION

    @classmethod
    def from_mapping(cls, raw: dict[str, Any]) -> "ScanRequestEnvelope":
        if not isinstance(raw, dict):
            raise ValueError("Request payload must be a JSON object")

        version = str(raw.get("schema_version") or SCHEMA_VERSION)
        if version.split(".")[0] != SCHEMA_VERSION.split(".")[0]:
            raise ValueError(
                f"Incompatible schema_version '{version}' (expected major {SCHEMA_VERSION.split('.')[0]})"
            )

        req_id = raw.get("request_id")
        if req_id is None or (isinstance(req_id, str) and not req_id.strip()):
            req_id_clean = str(uuid.uuid4())
        elif isinstance(req_id, str) and len(req_id) <= MAX_REQUEST_ID_CHARS:
            req_id_clean = req_id.strip()
        else:
            raise ValueError(f"request_id must be a string <= {MAX_REQUEST_ID_CHARS} chars")

        input_type = raw.get("type", raw.get("input_type", "auto"))
        if not isinstance(input_type, str) or input_type not in SUPPORTED_SCAN_TYPES:
            raise ValueError(
                f"Unsupported scan type '{input_type}'; expected one of {sorted(SUPPORTED_SCAN_TYPES)}"
            )

        value = raw.get("value")
        if not isinstance(value, str) or not value.strip():
            raise ValueError("value must be a non-empty string")
        max_len = LIMIT_BY_TYPE[input_type]
        if len(value) > max_len:
            raise ValueError(f"value exceeds {max_len}-character limit for type '{input_type}'")

        sender = raw.get("sender")
        cleaned_sender: str | None = None
        if sender is not None:
            if not isinstance(sender, str):
                raise ValueError("sender must be a string or null")
            if len(sender) > MAX_SENDER_CHARS:
                raise ValueError(f"sender exceeds {MAX_SENDER_CHARS}-character limit")
            cleaned_sender = sender.strip() or None

        return cls(
            value=value,
            input_type=input_type,
            sender=cleaned_sender,
            request_id=req_id_clean,
            schema_version=version,
        )


@dataclass(frozen=True)
class BridgeResponse:
    schema_version: str
    request_id: str
    status: ResponseStatus
    result: dict[str, Any] | None
    error: BridgeError | None
    duration_ms: float

    def as_dict(self) -> dict[str, Any]:
        return {
            "schema_version": self.schema_version,
            "request_id": self.request_id,
            "status": self.status,
            "result": self.result,
            "error": self.error.as_dict() if self.error is not None else None,
            "duration_ms": round(self.duration_ms, 2),
        }

    def to_json(self) -> str:
        return json.dumps(self.as_dict(), ensure_ascii=False)
