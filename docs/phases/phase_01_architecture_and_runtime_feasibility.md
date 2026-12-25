# Phase 01 — Architecture & Android Python Runtime Feasibility Gate

## 1. Role and Mission
Act as Android/Kotlin Architect + Senior Python Engineer. Prove whether **Chaquopy** (or a vetted offline alternative) runs `digital_kavach_python/` inside the actual Flutter Android Gradle stack **before** writing production bridge code.

## 2. Context and Source of Truth
- `docs/architecture/android_python_runtime_decision.md`
- `android/settings.gradle.kts` (AGP `8.7.3`, Kotlin `2.1.0`)
- `android/gradle/wrapper/gradle-wrapper.properties` (Gradle `8.12`)
- `android/app/build.gradle.kts` (`compileSdk = 36`, `minSdk = 26`, `ndkVersion = 27.0.12077973`, JVM `17`)

## 3. Previous Phase Reports to Read
- `docs/reports/initial_source_audit.md`
- `docs/reports/dependency_compatibility.md`
- `digital_kavach_python/PACKAGE_MANIFEST.json`

## 4. Prerequisites
- Machine with Android SDK, JDK 17, Flutter SDK (`3.22.2+`), and an Android emulator or physical device (API 26+).
- Passing desktop tests for `digital_kavach_python/`.

## 5. Scope Fence
Minimal throwaway feasibility spike (separate test branch or temporary isolated module). **Do not** refactor Flutter screens or remove Dart `RuleEngine`.

## 6. Exact Files to Create
- `docs/architecture/phase_01_feasibility_evidence.md` (real build logs, APK size, device OS, latency).
- Optional isolated spike directory `spikes/chaquopy_proof/` (do not pollute `lib/`).

## 7. Exact Files to Modify
- `docs/architecture/android_python_runtime_decision.md` (record `VERIFIED` or `FAILED` with evidence).
- `docs/reports/phase_reports.md` (append Phase 01 report).

## 8. Files That Must Not Be Touched
- `lib/features/**`, `lib/data/rules/**`, `functions/**`, `digital_kavach_python/detection/**`.

## 9. Detailed Technical Requirements
1. Configure Chaquopy Gradle plugin compatible with AGP `8.7.3`, Gradle `8.12`, Kotlin `2.1.0`.
2. Target Python `3.11` (or document highest Chaquopy-supported version and verify syntax compatibility).
3. Test `pip` install of `tldextract>=5.1,<6.0` (and verify fallback without it).
4. Bundle `digital_kavach_python/` (excluding `tests/`).
5. Call `MobileDetectionAdapter().scan_json(...)` on a real KYC/OTP message and URL in Airplane Mode.
6. Record APK size delta per ABI (`arm64-v8a`, `armeabi-v7a`), cold init ms, warm scan ms, peak RSS.

## 10. Class and Function Contracts
Invoke only `mobile_bridge.MobileDetectionAdapter.initialize()`, `.health_json()`, and `.scan_json(str)`.

## 11. Data and API Contracts
Validate output parses as Contract `v1.0.0` (`docs/architecture/python_flutter_contract.md`).

## 12. Database Changes
None. Use `log_predictions=False`.

## 13. Security Requirements
Verify zero outbound network calls during proof scan; do not bundle `sklearn`, `lightgbm`, `pandas`, or `.joblib`.

## 14. Error Handling
Verify missing KB returns `status = "runtime_unavailable"` without crashing the JVM.

## 15. Edge Cases
- Android read-only assets vs `config/settings.py` `mkdir()`.
- Devanagari UTF-8 round-trip across JNI/Chaquopy bridge.
- `minSdk = 26` + MediaPipe `tasks-genai:0.10.14` native library coexistence (`pickFirsts` / ABI splits).

## 16. Unit Tests
Re-run `python3 -m unittest discover -s digital_kavach_python/tests -v` if any Python compat tweak is needed.

## 17. Integration Tests
Execute 3 proof scans (`message`, `url`, `qr`) in Airplane Mode on emulator/device.

## 18. Regression Tests
Confirm existing Flutter app still builds cleanly after spike is isolated/removed.

## 19. Performance Requirements
Record (do not guess): cold init time, warm scan time, APK/AAB delta MB, RAM MB.

## 20. Exact Verification Commands
```powershell
flutter build apk --debug --target-platform android-arm64
adb shell am start ...
python3 -m unittest discover -s digital_kavach_python/tests -v
```

## 21. Expected Results
Either: (a) **PASS** with real `BridgeResponse` JSON returned offline + metrics, or (b) **FAIL** with exact Gradle/wheel error and documented offline alternative ADR.

## 22. Output Format
Decision (`GO` / `NO-GO`), exact versions used, metrics table, raw sample output JSON, risks discovered.

## 23. Phase Report Contract
Follow Section 13 of `docs/master_project_blueprint.md`.

## 24. Rollback Procedure
Delete spike directory or revert spike branch; leave `main` / working branch clean.

## 25. Next Phase Prerequisites
**HARD GATE:** Phases 04–12 require `GO` decision with verified offline runtime evidence.

## 26. Non-Negotiable Restrictions
- Do not assume Chaquopy compatibility without building and running on Android.
- Do not switch silently to a mandatory hosted API.
- Do not claim production readiness.
