# Python ↔ Flutter Versioned Contract (`v1.0.0`)

**Status:** **FROZEN `v1.0.0`** — Enforced identically across `digital_kavach_python/mobile_bridge/schemas.py`, `android/app/src/main/kotlin/com/digitalkavach/app/PythonBridge.kt`, and `lib/data/detection/python_detection_models.dart`.
**Rule:** Any breaking field change requires bumping the major version and updating both Python tests and Flutter contract tests together.

## Request Envelope

```json
{
  "schema_version": "1.0.0",
  "request_id": "550e8400-e29b-41d4-a716-446655440000",
  "type": "auto | message | url | qr | domain",
  "value": "<untrusted text, URL, domain, or decoded QR payload>",
  "sender": "<optional sender header/title or null>"
}
```

### Input Limits (enforced in `mobile_bridge/schemas.py`)

| `type` | Max `value` chars |
| :--- | :--- |
| `auto` | `50,000` |
| `message` | `50,000` |
| `url` | `8,192` |
| `qr` | `50,000` |
| `domain` | `255` |

`sender`: optional string `<= 256` chars. `request_id`: optional string `<= 128` chars (auto-generated UUIDv4 if omitted).

## Response Envelope

```json
{
  "schema_version": "1.0.0",
  "request_id": "550e8400-e29b-41d4-a716-446655440000",
  "status": "ok | incomplete | runtime_unavailable | error",
  "result": {
    "risk_score": 90.0,
    "verdict": "SCAM",
    "matched_indicators": [
      {
        "id": "...",
        "group": "message_behaviour",
        "severity": "strong",
        "description": "...",
        "source": "...",
        "confidence": 0.9,
        "weight": 40.0
      }
    ],
    "explanation": "...",
    "evidence_sources": ["..."],
    "confidence": 0.85,
    "recommended_action": "...",
    "dimensions": {
      "message_content_risk": 90.0,
      "domain_reputation_risk": 0.0,
      "sender_authenticity_risk": 0.0,
      "verified_threat_intelligence": 0.0
    },
    "sender_authenticity": "unknown",
    "input_type": "message",
    "model_version": "none",
    "timestamp": "2026-12-25T11:20:00+00:00"
  },
  "error": null,
  "duration_ms": 12.4
}
```

## Status Discriminator (Fail-Safe)

| `status` | Meaning | `result` | `error` | UI Requirement |
| :--- | :--- | :--- | :--- | :--- |
| `ok` | Scan completed normally | Exact `RiskResult.as_dict()` | `null` | Display verdict verbatim |
| `incomplete` | Engine caught an error boundary (`ERROR_HANDLED`) | `UNVERIFIED` `RiskResult` | `analysis_incomplete` | Warn user; **never** show `SAFE` |
| `runtime_unavailable` | KB missing/corrupt or `RiskEngine` failed to initialize | `null` | `engine_unavailable` (`retryable: true`) | Show offline-engine error + retry |
| `error` | Malformed JSON, invalid input, schema mismatch, or unexpected exception | `null` | `invalid_json` / `invalid_request` / `scan_failed` | Show error banner; **never** show `SAFE` |

## Health & Capabilities Method (`health()`)

Returns:
- `schema_version`, `status` (`"ready" | "degraded" | "unavailable"`)
- `runtime`: `python_version`, `engine_initialized`, `supported_scan_types`, `offline_capable`, `android_runtime_verified` (`false` until Phase 01), `optional_packages` (`tldextract`, `sqlalchemy`, `joblib`, `numpy`, `sklearn`)
- `knowledge_base`: `ok`, per-file `present`, `valid_json`, `size_bytes`, `sha256`
- `models`: `ml_inference_enabled`, `rules_only_mode`, per-model `binary_present`, `binary_sha256`, `metadata_present`, `calibration_present`, `version`, `warning`
- `database`: `present`, `integrity`, `populated`, `tables` (row counts only; zero raw user content)

## Timeouts & Cancellation

- Recommended Flutter call timeout: **10 s** (cold init), **5 s** (warm scan).
- On timeout, Flutter surfaces `error` / retryable state — **never** falls back silently to `SAFE`.
- Do not modify Python's `risk_score`, `verdict`, or `confidence` in Dart.

## Interim HTTP Bridge Alignment (`python_api/api.py`)

`python_api/api.py` currently exposes `POST /v1/scan` returning raw `RiskResult.as_dict()`. Phase 03/06 align it under the same `BridgeResponse` envelope when keeping the HTTP bridge as a dev harness.
