# Feature Preservation Matrix

Classification legend:
1. Implemented and verified
2. Implemented but not independently verified
3. Partially implemented
4. Planned only
5. Broken
6. Duplicate
7. Not required for target architecture

| Feature | Python | Flutter / Kotlin | Classification | Target Phase / Action |
| :--- | :--- | :--- | :--- | :--- |
| Message scam scanning (EN/HI/MR/Hinglish) | `MessageDetector` | `RuleEngine` (Dart) | **6 — Duplicate** | Phase 06–09: Python authoritative |
| Imported 594 rules (`v5.0.0-maximum-500-defense`) | `ImportedRuleEngine` | `assets/rules.json` | **6 — Duplicate** | Phase 09: retire duplicate Dart scoring after parity |
| Behavioural patterns & clause negation | `ScamPatternEngine`, `text_features.py` | Absent | **2 — Not independently verified** | Preserved verbatim in Python |
| URL & embedded-link analysis | `URLDetector` | Partial regex in Dart | **2 — Not independently verified** | Phase 06–07: Python authoritative |
| Domain & brand impersonation | `DomainDetector`, `BrandImpersonation` | Absent | **2 — Not independently verified** | Phase 06–07: expose `/domain` & results |
| UPI QR payload analysis (`upi://pay?...`) | `analyse_upi_uri` | `qr_payload.dart` | **6 — Duplicate** | Python scores; Flutter displays parsed UI fields |
| Camera QR / barcode decoding | Absent | `mobile_scanner`, `google_mlkit_barcode_scanning` | **1 — Implemented** | Keep in Flutter |
| Image OCR (Devanagari + Latin) | Absent | `ScannerService.extractTextFromImage` | **1 — Implemented** | Keep in Flutter; send extracted text to Python |
| Offline threat-intel lookup | `ThreatIndex` | Absent | **3 — Partially implemented** (no bundled DB) | Phase 05: optional private DB provisioning |
| Local `.joblib` ML inference | `models/prediction.py` | Absent | **3 — Conditional** (no binaries in Git) | Phase 05: hash-verified optional provisioning |
| On-device Gemma 2B INT4 | Absent | `MainActivity.kt` + `gemma_plugin_service.dart` | **3 — Discontinued plugin / external `.bin`** | Keep optional; never override Python verdict |
| Sentinel notification listener | Absent | `KavachSentinelService.kt` + `FastRuleEngine.kt` (12 rules) | **6 — Duplicate triage rules** | Phase 04/09: triage only → verify via Python |
| Share-sheet intake (`SEND`) | Absent | `share_intake.dart` | **1 — Implemented** | Preserve unchanged |
| Scan history feed (`HiveBoxes.feed`) | `PredictionLog` (no raw text) | `FeedScreen` | **1 — Implemented** | Keep UI metadata in Hive |
| Recovery Copilot + 1930 PDF | Absent | `lib/features/recovery/` | **1 — Implemented** | Preserve unchanged |
| Family Shield + Cloud Functions | Absent | `lib/features/family/`, `functions/index.js` | **1 — Implemented** | Preserve unchanged |
| 10-language l10n + Elder Mode + TTS | English explanations | `lib/core/l10n/`, `elder_mode.dart`, `tts_service.dart` | **1 — Implemented** | Preserve; wrap Python actions with localized headers |
| Runtime health / model / DB status | `mobile_bridge/health.py` | `HealthCenterScreen` | **1 — Verified on desktop** | Phase 07: surface in UI |
| Embedded Android Python runtime | `digital_kavach_python/` | `PythonBridge.kt` | **4 — Planned (UNVERIFIED)** | Phase 01 feasibility gate |
| Interim FastAPI HTTP bridge | `python_api/api.py` | `PythonBackendProvider` | **1 — Verified on Windows** | Keep for dev/server testing until Phase 01 passes |
| Streamlit web UI (`app.py`) | `app.py` | N/A | **7 — Not required on Android** | Excluded from `digital_kavach_python/` |
| Training / collection / reporting scripts | `scripts/`, `models/training/` | N/A | **7 — Not required on Android** | Excluded from `digital_kavach_python/` |
