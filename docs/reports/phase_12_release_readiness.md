# Phase 12 — Release Readiness & Go/No-Go Matrix

> **Overall Recommendation:** **CONDITIONAL / NO-GO FOR PLAY RELEASE** until local Android/Chaquopy build, device parity, and security checks pass. Code artifacts for Phases 00–09 are complete on branch `arena/f7f60436-digital-kavach`; platform builds and device benchmarks remain pending local execution.

## Completed in Repository (Verified)

- [x] **Python package (`digital_kavach_python/`):** Extracted from `vedantnagul-blip/digital-kavach` commit `82f3d4673957d614ed19fcfc1a589beb5dfccc6a` (disclosed: `digital-kavach-main (4).zip` was unavailable). Zero fabricated `.joblib` binaries or populated DBs.
- [x] **Frozen Contract `v1.0.0`:** `mobile_bridge/` (Python) + `PythonBridge.kt` (Android) + `python_detection_models.dart` / `python_detection_service.dart` (Flutter) all enforce `schema_version = "1.0.0"` and fail-safe non-`SAFE` errors.
- [x] **Env overrides & guarded FS init:** `digital_kavach_python/config/settings.py` honors `DK_DATA_DIR`, `DK_KB_DIR`, `DK_MODELS_DIR` and wraps `mkdir()` in `try/except OSError`.
- [x] **Android bridge & atomic installer:** `PythonResourceInstaller.kt` (SHA-256 verified atomic copy from `assets/kavach_py/` into `filesDir/kavach_py/`), reflection-safe `PythonBridge.kt` (compiles before Chaquopy plugin is enabled), wired into `MainActivity.kt` with `onDestroy()` cleanup.
- [x] **Android backup exclusions:** `backup_rules.xml` & `data_extraction_rules.xml` exclude `kavach_py/db`, `kavach_py/models`, `models`, and `kavach_sentinel_queue.xml`, bound in `AndroidManifest.xml`.
- [x] **Flutter client & UI:** `PythonDetectionService`, `EngineStatusBanner`, `VerdictCard` rules-only transparency banner, `HealthCenterScreen` status card (KB verification, ML `rules_only_mode`, SQLite provisioning), `PythonEngineDevScreen` diagnostics & 6-case latency smoke suite in Dev Hub (`SettingsScreen`), non-breaking `ai_router.dart` `STEP 2.5` wiring. `lib/data/rules/rule_engine.dart` retained until Android parity completes.
- [x] **Unit & parity baseline (Desktop Python 3.11.2):** `11/11` tests passing (`1.254s`), including negative security cases and 62-case parity corpus (`parity_golden_desktop.json`), plus Dart-side lossless deserialization test (`test/python_parity_golden_test.dart`).
- [x] **Phase 08 static privacy audit:** Confirmed 0 raw user text log calls and 0 outbound HTTP calls across `PythonBridge.kt`, `PythonResourceInstaller.kt`, `lib/data/detection/`, and `digital_kavach_python/mobile_bridge/`.
- [x] **Phase 10–11 release prep:** Added R8/ProGuard keep + `-dontwarn` rules (`android/app/proguard-rules.pro`), Windows/POSIX verification scripts (`scripts/verify_android_release.{ps1,sh}`), and device validation/Play release runbook (`docs/reports/phase_10_11_runbook.md`).
- [x] **Opt-in Gradle patch doc:** `docs/architecture/phase_01_chaquopy_gradle_patch.md` avoids unverified Gradle edits.

## Pending Local Execution (Required Before Release)

- [ ] **Chaquopy Gradle integration:** Apply `docs/architecture/phase_01_chaquopy_gradle_patch.md` and verify `flutter build apk --debug` / `--release`.
- [ ] **Flutter analyzer & tests:** Run `flutter analyze` and `flutter test test/python_detection_service_test.dart` (sandbox lacks `flutter`/`dart`).
- [ ] **Android Kotlin compilation:** Verify `PythonBridge.kt`, `PythonResourceInstaller.kt`, and `MainActivity.kt` compile cleanly under Gradle `8.12` / Kotlin `2.1.0` / `compileSdk 36`.
- [ ] **On-device parity & performance:** Replay the 62-case corpus on physical Android hardware (`arm64-v8a`) and measure cold init, warm p50/p95/max latency, RAM RSS, and APK size delta.
- [ ] **Upstream rule improvements:** Address `qr_upi_collect_note_59` (`SAFE 0.0`) and `msg_mixed_clause_negation_62` (`SAFE 11.4`) upstream with real labeled evaluation data before claiming accuracy certification.
- [ ] **ML model provisioning (optional):** Do not enable `ml_inference_enabled` until real, non-synthetic, SHA-256-verified `.joblib` binaries and calibration files pass evaluation.
- [ ] **Play Store signing, ProGuard/R8, privacy policy, and staged rollout.**

## Feature Preservation Check

Existing modules untouched and preserved:
- `lib/data/rules/rule_engine.dart` (fallback intact)
- Recovery, Family Shield (`functions/index.js`), Sentinel monitoring, Elder Mode, TTS, and 10-language l10n
- Interim FastAPI bridge (`python_api/`) and secret-free `lib/core/utils/api_keys.dart`
