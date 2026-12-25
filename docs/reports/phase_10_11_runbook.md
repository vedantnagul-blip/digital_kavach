# Phases 10 & 11 — Android Device Validation & Release Packaging Runbook

> **Status:** Ready to execute locally. Do **not** fill in numbers until measured on real Android hardware.

## Phase 10 — Performance & Device Validation Matrix

### Test Device Metadata (Fill In)
- Device model / SoC: `____________________`
- Android version / API level: `____________________`
- RAM: `____ GB`
- Build type: `debug / release` (`arm64-v8a`)
- Chaquopy version: `____________________`

### Measurements (Compare Against Desktop Baseline)

| Metric | Desktop Baseline (`Python 3.11.2`) | Android Target | Android Measured | Pass? |
| :--- | :---: | :---: | :---: | :---: |
| Cold `initialize()` | `48.22 ms` | `< 3,000 ms` | `____ ms` | `[ ]` |
| Warm scan median (p50) | `6.22 ms` | `< 100 ms` | `____ ms` | `[ ]` |
| Warm scan p95 | `8.32 ms` | `< 250 ms` | `____ ms` | `[ ]` |
| Warm scan max | `109.47 ms` | `< 500 ms` | `____ ms` | `[ ]` |
| Idle RSS (before init) | N/A | baseline | `____ MB` | `[ ]` |
| Post-init RSS delta | N/A | `< +120 MB` | `____ MB` | `[ ]` |
| APK delta (arm64-v8a) | N/A | `< +40 MB` | `____ MB` | `[ ]` |
| 62-case parity match | `62 / 62` | `62 / 62` | `____ / 62` | `[ ]` |

### How to Measure
1. Run `Settings → App Version (tap 7×) → Embedded Python Diagnostics & Parity`:
   - Tap **Initialize & Check Health** → record `init_ms`, `knowledge_base_ok`, `rules_only_mode`, `database_present`.
   - Tap **Run 6-Case On-Device Smoke & Latency Suite** → confirm `6/6` passed and record `median_ms`, `max_ms`.
2. Measure RSS via ADB:
   ```powershell
   adb shell dumpsys meminfo com.digitalkavach.app | Select-String "TOTAL PSS|Native Heap|Dalvik Heap"
   ```
3. Verify Airplane Mode offline behavior:
   - Turn on Airplane Mode (Wi-Fi + mobile data off).
   - Scan SMS, URL, domain, and UPI QR payloads; confirm zero network timeouts and truthful `rules_only_mode` banner.
4. Verify backup exclusions:
   - Confirm `backup_rules.xml` & `data_extraction_rules.xml` prevent backing up `kavach_py/db`, `kavach_py/models`, `models`, and `kavach_sentinel_queue.xml`:
   ```powershell
   adb shell dumpsys package com.digitalkavach.app | Select-String "ALLOW_BACKUP|fullBackupContent|dataExtractionRules"
   ```

## Phase 11 — Release Packaging Checklist

- [ ] Apply `docs/architecture/phase_01_chaquopy_gradle_patch.md` and lock Chaquopy version.
- [ ] Run `scripts/verify_android_release.ps1 -BuildRelease` (Windows) or `bash scripts/verify_android_release.sh --release` (macOS/Linux).
- [ ] Confirm `android/key.properties` is configured (do **not** ship debug-signed release APK/AAB; never commit `key.properties`).
- [ ] Confirm R8/ProGuard keeps `com.digitalkavach.app.PythonBridge`, `com.digitalkavach.app.PythonResourceInstaller`, and `com.chaquo.python.**` (`android/app/proguard-rules.pro` updated).
- [ ] Inspect AAB ABIs (`arm64-v8a`, `x86_64` for emulator / arm64-only if Play split preferred).
- [ ] Smoke-test all preserved features on the release build: Onboarding (10 languages), Elder Mode, TTS, OCR (Devanagari + Latin), QR camera, Share intake, Sentinel notifications, Recovery Copilot, Family Shield.
- [ ] Complete Play Console Data Safety declaration (state accurately: scans processed on-device by default; zero raw message text logged by Python bridge).
- [ ] Disclose honestly in release notes: rules-only mode active (no ML `.joblib` binaries yet) and known upstream rule gaps (`qr_upi_collect_note_59`, `msg_mixed_clause_negation_62`).
