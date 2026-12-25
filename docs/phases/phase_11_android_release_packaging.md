# Phase 11 — Android Release Packaging

## 1. Role and Mission
Act as DevOps / Release Engineer. Produce a reproducible, signed release APK/AAB bundling the verified offline Python engine, KB resources, and Flutter UI without debug flags, secrets, or unnecessary bloat.

## 2. Context and Source of Truth
- `android/app/build.gradle.kts` (signing, `isMinifyEnabled = true`, `isShrinkResources = true`, `proguard-rules.pro`)
- `android/app/proguard-rules.pro`
- `digital_kavach_python/PACKAGE_MANIFEST.json`

## 3. Previous Phase Reports to Read
- Phase 08, Phase 09, and Phase 10 reports.

## 4. Prerequisites
- Passing security audit, parity suite, and real-device benchmarks.

## 5. Scope Fence
Release build config, ProGuard/R8 keep rules (Chaquopy/Python classes if required), version bump, and clean-install smoke test.

## 6. Exact Files to Create
- `docs/reports/phase_11_release_build_report.md`

## 7. Exact Files to Modify
- `android/app/proguard-rules.pro` (keep rules verified against minified release build).
- `pubspec.yaml` (version increment only if requested).

## 8. Files That Must Not Be Touched
- Keystores/passwords (never commit `key.properties` or signing keys to Git).
- `digital_kavach_python/detection/**`.

## 9. Detailed Technical Requirements
- Build signed release APK (`--split-per-abi` or AAB) with R8 minification enabled.
- Inspect merged release `AndroidManifest.xml` to confirm:
  - **No** `usesCleartextTraffic="true"`.
  - **No** unexpected permissions added.
- Verify `python_api/` dev server is NOT required at runtime by the release APK.
- Verify `PACKAGE_MANIFEST.json` hashes match KB resources inside the packaged APK/AAB.
- Confirm release APK installs cleanly on a fresh device (no prior debug install) and scans offline.

## 10. Class and Function Contracts
Contract `v1.0.0` unchanged.

## 11. Data and API Contracts
Contract `v1.0.0` unchanged.

## 12. Database Changes
None.

## 13. Security Requirements
- Release signed with real release keystore (not debug fallback).
- Zero secrets hardcoded in Dart/Kotlin/Python/assets.
- ProGuard rules minimal and documented.

## 14. Error Handling
Verify R8 stripping does not break `MethodChannel`, Chaquopy reflection, or JSON parsing.

## 15. Edge Cases
- Upgrade install over previous version preserves Hive `prefs`, `feed`, and `recovery`.
- Clean install with Airplane Mode ON works immediately.

## 16. Unit Tests
Run `python3 -m unittest` and `flutter test` on the exact release commit.

## 17. Integration Tests
Install release APK on physical device → scan message/URL/QR offline → check Health Center → verify Recovery Copilot & Family Shield load.

## 18. Regression Tests
Verify Crashlytics receives no startup exceptions; verify OCR & camera QR still work under R8.

## 19. Performance Requirements
Record final release APK/AAB size and SHA-256 checksum.

## 20. Exact Verification Commands
```powershell
flutter build appbundle --release
flutter build apk --release --split-per-abi
```

## 21. Expected Results
Signed AAB + APK(s) built cleanly; offline clean-install smoke test passes with zero crashes.

## 22. Output Format
Artifact paths, SHA-256 checksums, sizes, manifest audit, device smoke-test evidence.

## 23. Phase Report Contract
Follow Section 13 of `docs/master_project_blueprint.md`.

## 24. Rollback Procedure
Keep previous signed release artifact and tag; do not overwrite published release tags.

## 25. Next Phase Prerequisites
Verified release build artifact and clean-install smoke-test pass.

## 26. Non-Negotiable Restrictions
- Do not commit signing keys or `key.properties`.
- Do not deploy/publish automatically to Play Store.
- Do not claim production certification based on build success alone.
