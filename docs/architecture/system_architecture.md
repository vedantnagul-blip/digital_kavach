# System Architecture

## Architectural Principles

1. **Single authoritative detector:** Python `RiskEngine` owns verdict, risk score, confidence, matched indicators, dimensions, explanation, and recommended action.
2. **Offline-first:** Scanning never opens submitted URLs, never performs DNS lookups, and never requires a cloud AI API.
3. **Fail-safe boundaries:** Operational errors, missing resources, and malformed inputs return explicit `error` / `runtime_unavailable` / `incomplete` envelopes — never `SAFE`.
4. **Clear storage ownership:** Python owns detection DB/KB/optional ML; Flutter Hive owns UI preferences, feed display metadata, and recovery checklists; Kotlin SharedPreferences owns Sentinel notification prefs/queue/dedup.
5. **Preserve existing app features:** Onboarding (10 languages), Elder Mode, OCR, QR camera scanning, Share intake, Sentinel Mode, Recovery Copilot, and Family Shield remain intact.

## Component Communication Flow

```mermaid
sequenceDiagram
    participant U as User / Android Intent
    participant F as Flutter (ScannerScreen / Service)
    participant K as Kotlin (PythonBridge / Worker)
    participant A as Python MobileDetectionAdapter
    participant E as RiskEngine (authoritative)

    U->>F: Paste text / URL / OCR text / decoded QR URI
    F->>F: Enforce UI state = Loading
    F->>K: MethodChannel invokeMethod("scan", requestJson v1.0.0)
    K->>A: Background thread: adapter.scan_json(requestJson)
    A->>A: Validate schema_version, type, length limits
    alt Invalid request
        A-->>K: status="error", code="invalid_request", result=null
    else Engine unavailable (e.g. missing KB)
        A-->>K: status="runtime_unavailable", code="engine_unavailable", result=null
    else Valid request
        A->>E: scan(value, input_type, sender) / scan_domain(value)
        E-->>A: RiskResult.as_dict()
        A-->>K: status="ok" | "incomplete", result=<exact dict>
    end
    K-->>F: JSON string on main thread
    F->>F: Render verdict verbatim + status banner
```

## Runtime Lifecycle

1. **App launch:** Flutter initializes Firebase, Crashlytics, Hive (`HiveBoxes.openAll()`), and WorkManager (unchanged in `lib/main.dart`).
2. **Resource provisioning (Phase 05):** First launch extracts bundled KB JSONs into app-private storage and verifies SHA-256 against `PACKAGE_MANIFEST.json`.
3. **Lazy engine init:** `MobileDetectionAdapter.initialize()` runs off the UI thread on first scan or when `HealthCenterScreen` requests status.
4. **Scan execution:** Dispatched on a single-threaded/bounded background executor so `RiskEngine` and `ThreatIndex` remain thread-safe and UI stays responsive.
5. **Low-memory / shutdown:** `adapter.shutdown()` releases `RiskEngine`; next scan re-initializes cleanly.

## Interim vs Target Transport

| Mode | Transport | Purpose | Current Status |
| :--- | :--- | :--- | :--- |
| **Interim (already built on branch)** | HTTP JSON (`python_api/api.py` ↔ `PythonBackendProvider`) | Fast desktop/dev testing & optional self-hosted server | Working end-to-end on Windows (`msg-2026-12-24-group42`) |
| **Target (gated on Phase 01)** | Embedded Android Python via Kotlin `MethodChannel` | 100% offline inside Android app | **UNVERIFIED** (pending Chaquopy feasibility proof) |
