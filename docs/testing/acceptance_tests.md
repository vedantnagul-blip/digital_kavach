# End-to-End Acceptance Criteria

All items must have attached evidence before Phase 12 sign-off.

- [ ] **Phase 01 evidence:** Chaquopy (opt-in patch in `docs/architecture/phase_01_chaquopy_gradle_patch.md`) builds on AGP `8.7.3` / Kotlin `2.1.0` / `minSdk 26` and runs offline on Android (`PENDING LOCAL ANDROID EXECUTION`).
- [x] **Single authoritative engine (contract & client):** Flutter `RiskResultData.toVerdict()` maps Python `verdict`, `risk_score`, and `confidence` unmodified (`lib/data/detection/python_detection_models.dart`).
- [ ] **Zero duplicate scoring:** Duplicate Dart `RuleEngine` scoring intentionally **retained** until Android parity sign-off completes (`PENDING LOCAL ANDROID EXECUTION`).
- [ ] **Offline-first verified on Android:** Message, URL, domain, auto, and QR payload scans succeed in Airplane Mode (`PENDING LOCAL ANDROID EXECUTION`; desktop offline verified across 62 cases).
- [x] **Fail-safe verified (desktop + client design):** `error`, `incomplete`, `runtime_unavailable`, timeout, and `UNVERIFIED` never map to `SAFE` (`test_security_negative_cases` passed; Dart tests written in `test/python_detection_service_test.dart`, execution pending Flutter CLI).
- [x] **Resource integrity (desktop + installer code):** All 5 KB JSONs SHA-256 verified in `PACKAGE_MANIFEST.json`; `PythonResourceInstaller.kt` enforces atomic copy + SHA-256 verification on Android (`PENDING LOCAL ANDROID EXECUTION`).
- [x] **Model truthfulness:** Missing `.joblib` binaries clearly report `rules_only_mode: true` in Python `health()`, `EngineStatusBanner`, and `HealthCenterScreen`.
- [x] **Privacy & backup exclusions:** Android `backup_rules.xml` & `data_extraction_rules.xml` bound in `AndroidManifest.xml` excluding `kavach_py/db`, `kavach_py/models`, `models`, and `kavach_sentinel_queue.xml`. Static audit confirmed 0 raw user text log statements and 0 outbound network calls in bridge/adapter/service code.
- [x] **Release prep artifacts:** R8/ProGuard rules updated (`android/app/proguard-rules.pro`), automated local scripts added (`scripts/verify_android_release.{ps1,sh}`), and device runbook written (`docs/reports/phase_10_11_runbook.md`).
- [ ] **Existing features preserved (device smoke):** Onboarding (10 langs), Elder Mode, TTS, OCR, camera QR, Share intake, Sentinel Mode, Recovery Copilot, Family Shield (`PENDING LOCAL ANDROID EXECUTION`; modules left untouched).
- [ ] **Parity passed:** Desktop baseline passed 62/62 cases (`parity_golden_desktop.json`) + Dart golden schema test written (`test/python_parity_golden_test.dart`); Android parity **`PENDING LOCAL ANDROID EXECUTION`**.
- [ ] **Performance measured:** Desktop Python 3.11.2 baseline recorded (`48.22 ms` cold, `6.22 ms` warm median, `8.32 ms` p95, `109.47 ms` max); Android hardware RSS/latency/APK delta **`PENDING LOCAL ANDROID EXECUTION`**.
- [x] **Honest release note:** Upstream limitations (`qr_upi_collect_note_59` → `SAFE 0.0`, `msg_mixed_clause_negation_62` → `SAFE 11.4`), missing zip source disclosure, and non-certified accuracy explicitly documented in `docs/reports/phase_09_parity_results.md` and `docs/reports/phase_12_release_readiness.md`.
