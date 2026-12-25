# Digital Kavach — Master Project Blueprint

> **Single Architectural Source of Truth**
> - **Status:** Engineering Blueprint (Android embedded Python runtime: **UNVERIFIED**)
> - **Flutter repository:** `vedantnagul-blip/digital_kavach` (branch `arena/f7f60436-digital-kavach`, commit `2c59f47`)
> - **Python repository:** `vedantnagul-blip/digital-kavach` (commit `82f3d4673957d614ed19fcfc1a589beb5dfccc6a`)
>   - *Source note:* `digital-kavach-main (4).zip` was not attached in this workspace; the Python audit and `digital_kavach_python/` extraction were performed against the GitHub `main` commit above.
> - **Portable runtime package:** `digital_kavach_python/` (`0.1.0-alpha`, contract `1.0.0`, 9/9 desktop stdlib tests passing)
> - **Release posture:** **Development / validation build — NOT certified for production scam detection.**

---

## 6.1 Product Overview

- **Product identity:** Digital Kavach — offline-first Indian scam detection & fraud recovery Android application.
- **Problem statement:** Users in India receive high-volume SMS, WhatsApp, Telegram, QR, and phishing-link scams in English, Hindi, Marathi, Hinglish, and regional scripts. Many existing tools require paid cloud APIs, leak private messages off-device, or fail when offline.
- **Solution:** One unified Flutter Android application backed by the existing Python Digital Kavach `RiskEngine` as the **single authoritative detection engine**, preserving existing Flutter UI, Sentinel Mode notifications, OCR, QR camera scanning, Recovery Copilot, and Family Shield.
- **Target users:** Indian smartphone users, senior citizens (Elder Mode), and family guardians (Family Shield).
- **User personas:**
  1. *Elder / non-technical user* — pastes or shares suspicious messages/screenshots, relies on clear RED/AMBER/GREEN verdicts + TTS in 10 Indian languages.
  2. *Everyday UPI user* — scans QR codes (`upi://pay?...`) and links before paying.
  3. *Family guardian* — pairs with elder devices via Family Shield (`functions/index.js`) and assists during Golden Hour recovery (`1930` / `cybercrime.gov.in`).
- **Core objectives:**
  - Python (`digital_kavach_python/`) is the sole authoritative detector for message, URL, domain, auto, and QR-decoded payloads.
  - Zero duplicate scam-scoring engines once migration completes.
  - Offline-first inference with explicit capability/model/DB truthfulness.
  - Fail-safe error semantics: an exception or unknown input **never** becomes `SAFE`.
- **Non-goals:**
  - Replacing Flutter UI or removing Recovery Copilot, Family Shield, or localization.
  - Treating synthetic datasets as independent real-world validation.
  - Claiming ML inference is active when `.joblib` binaries are absent.
  - Performing camera QR decoding inside Python (handled by Flutter `mobile_scanner` / `google_mlkit_barcode_scanning`).
- **Deployment scope:** Android v1 (`com.digitalkavach.app`, `minSdk = 26`, `compileSdk = 36`, `ndkVersion = 27.0.12077973`, Java/Kotlin 17).
- **Offline-first requirements:** Core rule, URL/domain, brand-impersonation, UPI payload, and threat-index lookups operate with zero network calls and zero DNS lookups.

---

## 6.2 Existing and Final Feature Inventory

See full audit matrix in [`docs/reports/feature_preservation_matrix.md`](reports/feature_preservation_matrix.md). Summary:

| Feature | Existing Python Location | Existing Flutter Location | Status | Target Owner |
| :--- | :--- | :--- | :--- | :--- |
| Message scam scanning (EN/HI/MR/Hinglish) | `detection/message_detector.py` | `lib/data/rules/rule_engine.dart` | **Duplicate** (rules v5.0.0 in both) | **Python** |
| URL & embedded-link analysis | `detection/url_detector.py` | Partial regex inside `rule_engine.dart` | Implemented in Python (not independently validated) | **Python** |
| Domain & brand impersonation | `detection/domain_detector.py`, `brand_impersonation.py` | Absent | Implemented in Python | **Python** |
| UPI QR **payload** parsing (`upi://pay?...`) | `detection/url_detector.py:analyse_upi_uri` | `lib/features/scanner/models/qr_payload.dart` | Duplicate | **Python** (analysis) / Flutter (display) |
| QR **camera/image** decoding | Not implemented | `mobile_scanner`, `google_mlkit_barcode_scanning` | Implemented in Flutter | **Flutter** |
| Image OCR (Devanagari + Latin) | Not implemented | `google_mlkit_text_recognition` (`ScannerService`) | Implemented in Flutter | **Flutter** |
| Behavioural scam patterns | `detection/scam_patterns.py` | Absent | Implemented in Python | **Python** |
| Imported 594 rules (`v5.0.0-maximum-500-defense`) | `detection/imported_rule_engine.py` | `assets/rules.json` + `rule_engine.dart` | **Duplicate** | **Python** (retire duplicate Dart scoring after parity gate) |
| Offline threat-intelligence lookup | `database/repository.py:ThreatIndex` | Absent | Partially implemented (DB unpopulated in source) | **Python** |
| Optional local ML (`message`/`url`/`brand`) | `models/prediction.py` | Absent | **Conditional** (`.joblib` absent in Git) | **Python** |
| On-device Gemma 2B INT4 | Absent | `MainActivity.kt` + `gemma_plugin_service.dart` | Implemented (requires external `.bin` weights) | **Optional secondary UX helper** (must not override Python verdict) |
| Kotlin Sentinel notification listener | Absent | `KavachSentinelService.kt` + `FastRuleEngine.kt` (12 rules) | **Duplicate** triage rules | **Android/Kotlin** (triggers Python analysis via bridge/queue) |
| HTTP FastAPI bridge (interim) | `python_api/api.py` (on current branch) | `lib/data/ai/python_backend_provider.dart` | Implemented (requires external server) | **Interim dev bridge** (superseded by embedded runtime once feasibility gate passes) |
| Recovery Copilot + 1930 PDF | Absent | `lib/features/recovery/` | Implemented in Flutter | **Flutter** |
| Family Shield + Firebase Functions | Absent | `lib/features/family/` + `functions/index.js` | Implemented in Flutter/Node | **Flutter + Firebase** |
| Health, model & DB status | `main.py:cmd_status`, `mobile_bridge/health.py` | `lib/features/sentinel/health/` | Implemented in Python (`mobile_bridge`) | **Python → Flutter** |

---

## 6.3 Final System Architecture

```mermaid
flowchart TB
    subgraph Flutter["Flutter Android App (UI & Lifecycle)"]
        UI["Screens: ScannerScreen, ScanResultScreen,\nFeedScreen, HealthCenterScreen, SettingsScreen"]
        Intake["Intake: ShareIntakeListener, mobile_scanner,\nML Kit OCR (Devanagari/Latin), Sentinel Queue"]
        Service["DetectionService (Contract v1.0.0 client)"]
        LocalUI["Hive prefs/feed/recovery\n(UI state only, no independent scoring)"]
    end

    subgraph Android["Android / Kotlin Layer"]
        Bridge["PythonBridge (MethodChannel)\nBackground Dispatch + Lifecycle"]
        Sentinel["KavachSentinelService\n(NotificationListenerService)"]
        Gemma["Optional MediaPipe Gemma Channel\n(com.digitalkavach.app/edge_llm)"]
    end

    subgraph Python["Authoritative Python Engine (digital_kavach_python/)"]
        Adapter["mobile_bridge.MobileDetectionAdapter\n(schema v1.0.0, strict validation, safe errors)"]
        Health["mobile_bridge.health\n(KB SHA-256, model flags, read-only SQLite)"]
        RE["detection.risk_engine.RiskEngine"]
        MD["MessageDetector + ScamPatternEngine\n+ ImportedRuleEngine (594 rules)"]
        UD["URLDetector + DomainDetector\n+ BrandImpersonation + analyse_upi_uri"]
        TI["database.repository.ThreatIndex\n(stdlib sqlite3 + KB JSONs)"]
        ML["models.prediction\n(optional, lazy joblib/numpy)"]
    end

    UI --> Intake --> Service
    UI --> LocalUI
    Sentinel --> Bridge
    Service --> Bridge
    Bridge --> Adapter
    Adapter --> Health
    Adapter --> RE
    RE --> MD
    RE --> UD
    MD --> UD
    UD --> TI
    MD --> ML
    UD --> ML
```

Detailed diagrams and lifecycle flows: [`docs/architecture/system_architecture.md`](architecture/system_architecture.md).

---

## 6.4 Module Specifications

| Module | Path | Inputs | Outputs | Owner | Error Contract |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `MobileDetectionAdapter` | `digital_kavach_python/mobile_bridge/adapter.py` | `dict` / JSON string (`schema_version`, `request_id`, `type`, `value`, `sender`) | `BridgeResponse` (`status`, `result`, `error`, `duration_ms`) | Python | Never emits `SAFE` on error |
| `health` | `digital_kavach_python/mobile_bridge/health.py` | Optional `kb_dir`, `models_dir`, `db_path` | Runtime, KB SHA-256, model flags, read-only SQLite report | Python | Degrades status truthfully |
| `RiskEngine` | `digital_kavach_python/detection/risk_engine.py` | `value: str`, `input_type`, `sender` | `RiskResult` (`as_dict()`) | Python | `_error_result` → `UNVERIFIED` |
| `MessageDetector` | `digital_kavach_python/detection/message_detector.py` | `text: str`, `sender` | `DetectionResult` | Python | Bounded 50,000 chars |
| `URLDetector` | `digital_kavach_python/detection/url_detector.py` | `url: str` / `upi://...` | `DetectionResult` | Python | Bounded 8,192 / 50,000 chars |
| `DomainDetector` | `digital_kavach_python/detection/domain_detector.py` | `domain: str` | `DetectionResult` | Python | Static only; no DNS |
| `ThreatIndex` | `digital_kavach_python/database/repository.py` | KB JSONs + optional SQLite DB | Lookup dict | Python | Optional DB; never crashes offline |
| `PythonBackendProvider` (interim) | `lib/data/ai/python_backend_provider.dart` | `ScanRequest` | `Verdict` (via HTTP `/v1/scan`) | Flutter | Throws `KavachException` |
| `SentinelBridge` | `android/.../SentinelBridge.kt` | MethodChannel `kavach/sentinel` | Status / JSON queue | Kotlin | Safe prefs defaults |

---

## 6.5 Detection Engine Architecture

See [`docs/architecture/python_engine_architecture.md`](architecture/python_engine_architecture.md).

Key invariants preserved verbatim from `detection/risk_engine.py`:
- Four separate evidence dimensions: `message_content_risk`, `domain_reputation_risk`, `sender_authenticity_risk` (always `0.0` in total score), `verified_threat_intelligence`.
- Score thresholds: `SCAM >= 70.0`, `SUSPICIOUS > 29.9`, `SAFE <= 29.9`.
- Unknown URL/domain without positive allowlist is upgraded from `SAFE` → **`UNVERIFIED`**.
- `ImportedRuleEngine` wraps 594 rules (`v5.0.0-maximum-500-defense`) with a **20-point total cap** — imported rules alone can never produce `SCAM`.
- Input limits: `MAX_MESSAGE_CHARS = 50_000`, `MAX_URL_CHARS = 8_192`, `MAX_QR_CHARS = 50_000`.
- Zero network calls, zero DNS lookups, zero URL fetching.

---

## 6.6 Python-Flutter Integration Architecture

See [`docs/architecture/android_python_runtime_decision.md`](architecture/android_python_runtime_decision.md).

Summary of options evaluated:
1. **Chaquopy embedded Python (Android-only, primary offline candidate — UNVERIFIED):**
   - Current Flutter Android build: AGP `8.7.3`, Gradle `8.12`, Kotlin `2.1.0`, `compileSdk = 36`, `minSdk = 26`, `ndkVersion = 27.0.12077973`, JVM 17.
   - Rules-only closure in `digital_kavach_python/` runs on **pure Python 3.11 stdlib** (+ optional pure-Python `tldextract`), avoiding `lightgbm`, `pandas`, `scikit-learn`, `dnspython`, `python-whois`, `streamlit`.
   - **Blocked pending Phase 01 feasibility proof** on a real Android Gradle build.
2. **Localhost/LAN/Cloud Run FastAPI HTTP bridge (`python_api/api.py`, already implemented on this branch):**
   - Proven working end-to-end on Windows (`POST /v1/scan` returned real `msg-2026-12-24-group42` verdict).
   - Valid for **development, desktop testing, and optional server deployment**, NOT a substitute for mandatory offline-first Android runtime.
3. **Pure-Dart port / ONNX/TFLite:**
   - Not recommended as primary path because it violates the single-engine rule (risks divergence from Python's `RiskEngine`).

---

## 6.7 Data Model and Database Architecture

See [`docs/architecture/database_schema.md`](architecture/database_schema.md) and [`docs/architecture/resource_management.md`](architecture/resource_management.md).
- **Python owns:** `digital_kavach.db` (12 SQLAlchemy tables; `ThreatIndex` reads `threat_indicators` via stdlib `sqlite3`) + 5 KB JSONs + optional verified `.joblib` artifacts.
- **Flutter owns:** Hive boxes (`prefs`, `cache`, `feed`, `queue`, `ai_state`, `recovery`) for UI state, history display metadata, and recovery checklists.
- **Android Kotlin owns:** `SharedPreferences` (`kavach_sentinel_prefs`, `kavach_sentinel_queue`, `kavach_dedup`).
- **Rule:** Never duplicate threat-intelligence tables inside Hive.

---

## 6.8 UI/UX Specifications

| Existing Flutter Screen | Route (`app_router.dart`) | UI Responsibility | Python Bridge Call | States Required |
| :--- | :--- | :--- | :--- | :--- |
| `ScannerScreen` | `/scan` | Paste text, URL, image OCR, camera QR (`mobile_scanner`) | `scan(type: auto/message/url/qr)` | Loading, empty, runtime-unavailable, invalid-input |
| `ScanResultScreen` | `/scan/result`, `/qr-result` | Render `VerdictCard`, `ScoreGauge`, `ReasonList`, `ActionList`, `ProviderChip`, `DisclaimerFooter` | Displays verbatim `result` + `status` | `ok`, `incomplete` (`UNVERIFIED`), `runtime_unavailable`, `error` |
| `FeedScreen` / `FeedDetailScreen` | `/feed`, `/feed/detail`, `/verdict` | Display scan history metadata (no raw private messages stored by Python) | None (reads Hive `feed`) | Empty, loaded, legacy entry |
| `HealthCenterScreen` | `/settings/health` | Sentinel status + Python runtime/KB/model/DB status | `health()` | `ready`, `degraded`, `unavailable` |
| `SettingsScreen` | `/settings` | Theme, language (10 locales), Elder Mode, consent | Read-only status summary | Loaded, error |
| `RecoveryScreen` | `/recovery` | Golden Hour 1930 workflow & PDF generation | None | Preserved unchanged |
| `FamilyScreen` | `/family`, `/family/pair-qr`, `/family/scan-pair` | Firebase Functions pairing (`functions/index.js`) | None | Preserved unchanged |
| `DevRulesHarnessScreen` / `AiPanelScreen` | `/dev/rules`, `/dev/ai`, `/dev/tests` | Dev diagnostics | Optional `health()` + parity runner | Dev only |

---

## 6.9 Technology Stack

| Layer | Technology & Verified Version |
| :--- | :--- |
| Flutter SDK | Dart `>=3.4.0 <4.0.0`, Flutter `3.22.2` (observed in user build logs) |
| Flutter State & Routing | `flutter_riverpod: ^2.5.1` (locked `2.6.1`), `go_router: ^14.0.0` (locked `14.8.1`) |
| Flutter Storage | `hive: ^2.2.3`, `hive_flutter: ^1.1.0`, `shared_preferences: ^2.2.3` |
| Flutter Intake / OCR / QR | `receive_sharing_intent: ^1.8.0`, `mobile_scanner: ^5.1.1`, `google_mlkit_text_recognition: ^0.13.0`, `google_mlkit_barcode_scanning: ^0.12.0`, `image_picker: ^1.1.2` |
| Flutter Firebase / Cloud | `firebase_core`, `firebase_auth`, `cloud_firestore`, `cloud_functions`, `firebase_crashlytics`, `google_sign_in` |
| Flutter Edge AI (optional) | `flutter_gemma: 0.2.0` (discontinued upstream; noted in `pubspec get`) + `com.google.mediapipe:tasks-genai:0.10.14` |
| Android / Gradle | AGP `8.7.3`, Gradle `8.12`, Kotlin `2.1.0`, `compileSdk = 36`, `minSdk = 26`, `ndkVersion = 27.0.12077973`, JVM `17` |
| Python Engine | Python `3.11+` (tested on `3.11.2` in sandbox); `digital_kavach_python/` runs rules-only on stdlib (`tldextract>=5.1,<6.0` recommended) |
| Python Interim API | `python_api/` (`fastapi`, `uvicorn[standard]`, `pydantic>=2.0`) |

---

## 6.10 Complete Target Directory Structure

```text
digital_kavach/
├── android/app/src/main/kotlin/com/digitalkavach/app/
│   ├── MainActivity.kt              # Hosts SentinelBridge, edge_llm, future PythonBridge
│   ├── SentinelBridge.kt            # Existing MethodChannel kavach/sentinel
│   ├── KavachSentinelService.kt     # Existing NotificationListenerService
│   └── PythonBridge.kt              # Phase 04 (planned, gated on Phase 01)
├── lib/
│   ├── core/                        # Theme, l10n (10 langs), router, errors, tts
│   ├── data/
│   │   ├── ai/                      # Existing AiRouter + python_backend_provider.dart (interim)
│   │   ├── detection/               # Phase 06 (planned: PythonDetectionService contract v1.0.0)
│   │   ├── local/                   # Hive boxes (UI state only)
│   │   ├── rules/                   # Existing Dart RuleEngine (deprecated after Phase 09 parity)
│   │   └── firebase/                # Auth & user repos (preserved)
│   └── features/                    # Existing screens (scanner, sentinel, recovery, family, settings, onboarding)
├── digital_kavach_python/           # Deliverable B: self-contained portable runtime package
│   ├── config/                      # settings.py, logging_config.py
│   ├── detection/                   # Authoritative RiskEngine & detectors
│   ├── database/                    # SQLAlchemy models/conn + sqlite3 ThreatIndex
│   ├── datasets/preprocessing.py    # Offline normalizer (tldextract optional)
│   ├── features/                    # url/domain/text feature extractors
│   ├── models/                      # prediction.py + *.metadata.json (NO .joblib)
│   ├── knowledge_base/              # 5 SHA-256-verified JSON files
│   ├── mobile_bridge/               # adapter.py, schemas.py, health.py
│   ├── tests/test_mobile_bridge.py  # 9/9 passing desktop stdlib tests
│   ├── PACKAGE_MANIFEST.json        # Real hashes, excluded modules, test results
│   ├── DEPENDENCY_COMPATIBILITY.md
│   ├── requirements-android.txt
│   └── requirements-development.txt
├── python_api/                      # Existing interim FastAPI HTTP bridge
├── functions/                       # Existing Node.js Firebase Functions (Family Shield)
└── docs/                            # Deliverable A: complete blueprint & phase prompts
```

---

## 6.11 Security, Privacy and Reliability

See [`docs/architecture/security_architecture.md`](architecture/security_architecture.md). Core invariants: no raw private-message logging by default, zero network/DNS calls during scanning, no arbitrary Python execution from Flutter, SHA-256 verification for KB and optional `.joblib` models, strict input limits, and fail-safe `error`/`incomplete` responses.

## 6.12 Development Roadmap

See [`docs/project_roadmap.md`](project_roadmap.md) and [`docs/architecture/phase_dependency_graph.md`](architecture/phase_dependency_graph.md) (Phases 00–12).

## 6.13 Acceptance Criteria

See [`docs/testing/acceptance_tests.md`](testing/acceptance_tests.md).

## 6.14 Risks and Mitigations

See [`docs/reports/risk_register.md`](reports/risk_register.md).

## 6.15 Future Roadmap (Out of Current Scope)

- Independent, human-reviewed EN/HI/MR/Hinglish validation corpus (`data/validation/`).
- Signed, hash-verified on-device ML model distribution (once Android native wheels are proven).
- Incremental signed threat-intelligence delta packs.
- Replacing discontinued `flutter_gemma: 0.2.0` if local LLM remains desired.
- iOS runtime evaluation (`ios/` directory is not present in this Android v1 repository).

## 6.16 Glossary

- **Authoritative Engine:** Python `RiskEngine` inside `digital_kavach_python/`.
- **Contract v1.0.0:** Versioned JSON request/response envelope in `mobile_bridge/schemas.py`.
- **Functional Parity:** Identical verdict, risk score, and indicators between desktop Python and Android runtime for the same input. *Not* identical to real-world accuracy.
- **KB:** `knowledge_base/` JSON resources (`brand_domains`, `verified_domains`, `indian_scam_patterns`, `scam_taxonomy`, `imported_rules_v5_original`).
- **Rules-only mode:** Operation when zero `.joblib` binaries are present (`ml_inference_enabled: false`).
- **Sentinel Mode:** Android `NotificationListenerService` (`KavachSentinelService.kt`) triage pipeline.
- **UNVERIFIED:** Explicit verdict returned for unknown URLs/domains lacking allowlist evidence or when an analysis error boundary catches an exception; **never** `SAFE`.
