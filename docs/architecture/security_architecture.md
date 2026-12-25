# Security & Privacy Architecture

## Core Threat Model & Controls

| Threat | Control | Verified Location |
| :--- | :--- | :--- |
| **Private message leakage** | Zero raw user text stored in Python `PredictionLog`; zero cloud API calls required for scanning; `log_predictions=False` default in `MobileDetectionAdapter` and `python_api/api.py` | `database/models.py`, `mobile_bridge/adapter.py`, `python_api/api.py` |
| **Malicious URL opening / SSRF** | Detection never opens URLs, follows redirects, or performs DNS lookups | `datasets/preprocessing.py`, `detection/url_detector.py` |
| **ReDoS / oversized payload DoS** | Strict input length bounds (`msg=50,000`, `url=8,192`, `qr=50,000`, `domain=255`, `sender=256`) | `mobile_bridge/schemas.py`, `detection/risk_engine.py` |
| **Unsafe model deserialization** | `joblib.load()` is pickle execution; path-traversal guarded (`_MODEL_NAME` regex + `resolve()`); require SHA-256 verification before provisioning any `.joblib`; never accept user-supplied models | `models/prediction.py`, `mobile_bridge/health.py` |
| **Arbitrary Python execution** | Flutter only invokes typed adapter methods (`scan`, `health`, `initialize`, `shutdown`) with validated JSON; **never** exposes `exec`/`eval` | `mobile_bridge/adapter.py` |
| **False `SAFE` on error** | `BridgeResponse.status` separates `ok`, `incomplete`, `runtime_unavailable`, `error`; `VerdictLevelX.fromWire()` maps `UNVERIFIED` and unknown strings to `amber` | `mobile_bridge/schemas.py`, `lib/data/rules/score_aggregator.dart` |
| **Cleartext traffic in release** | `android:usesCleartextTraffic="true"` exists **only** in `android/app/src/debug/AndroidManifest.xml`; release builds enforce HTTPS | `android/app/src/debug/AndroidManifest.xml` |
| **Interim HTTP auth** | Constant-time `hmac.compare_digest` check for `x-api-key` when `KAVACH_API_KEY` is set | `python_api/api.py` |
| **Hardcoded secrets in Git** | `lib/core/utils/api_keys.dart` restored as secret-free `String.fromEnvironment(...)` stub; Python config uses env vars only | `lib/core/utils/api_keys.dart`, `config/settings.py` |
| **Permission minimization** | Existing manifest permissions (`INTERNET`, `POST_NOTIFICATIONS`, `FOREGROUND_SERVICE`, `CAMERA`, etc.) preserved; Python engine adds **zero** new Android permissions | `android/app/src/main/AndroidManifest.xml` |

## Residual Risks (Documented Honestly)

- Upstream `imported_rule_engine.py` uses Python's `re` engine (input length is bounded, though no hard regex execution timeout exists — see `docs/RULES_JSON_INTEGRATION.md`).
- `PredictionLog` retention is operator-controlled (no automatic deletion job yet).
- Android `allowBackup` / device-to-device backup rules should exclude private detection caches/DBs in Phase 08.
- No independent third-party security audit or certification has been completed.
