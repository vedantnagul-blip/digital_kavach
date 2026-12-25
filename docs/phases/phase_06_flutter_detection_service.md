# Phase 06 — Flutter Detection Service (Contract v1.0.0 Client)

## 1. Role and Mission
Act as Senior Flutter Engineer. Build a clean, Riverpod-provided `PythonDetectionService` that talks to `com.digitalkavach.app/python_engine` using frozen Contract `v1.0.0` and preserves Python's verdict, risk score, and confidence verbatim.

## 2. Context and Source of Truth
- `docs/architecture/python_flutter_contract.md`
- `lib/features/scanner/models/verdict.dart`
- `lib/features/scanner/models/scan_request.dart`
- `lib/data/ai/python_backend_provider.dart` (interim HTTP client reference)
- `lib/data/ai/ai_router.dart`

## 3. Previous Phase Reports to Read
- Phase 03, Phase 04, and Phase 05 reports.

## 4. Prerequisites
- Working `PythonBridge.kt` and verified Phase 05 resources.

## 5. Scope Fence
`lib/data/detection/**` and unit tests only. Keep existing `lib/data/rules/rule_engine.dart` untouched until Phase 09 parity passes.

## 6. Exact Files to Create
- `lib/data/detection/python_detection_models.dart` (typed `DetectionEnvelope`, `EngineHealth`, `DetectionStatus`).
- `lib/data/detection/python_detection_service.dart` (MethodChannel client with timeouts + strict Contract v1.0.0 parsing).
- `test/python_detection_service_test.dart`

## 7. Exact Files to Modify
- Minimal additive wiring in `lib/features/scanner/scanner_service.dart` and/or `lib/data/ai/ai_router.dart` (feature-flagged until Phase 07/09).

## 8. Files That Must Not Be Touched
- `lib/data/rules/**` (preserve until Phase 09 parity sign-off).
- `lib/features/recovery/**`, `lib/features/family/**`, `functions/**`.

## 9. Detailed Technical Requirements
- Invoke MethodChannel `com.digitalkavach.app/python_engine` (`initialize`, `health`, `scan`, `shutdown`).
- Apply explicit timeouts: 10 s cold init, 5 s warm scan.
- Parse `status` strictly: `ok`, `incomplete`, `runtime_unavailable`, `error`.
- **Never** alter `risk_score`, `verdict`, or `confidence` returned by Python.
- **Never** map `error`, `incomplete`, `runtime_unavailable`, or timeout to `SAFE`.
- Support all 5 scan types (`auto`, `message`, `url`, `qr`, `domain`) and pass raw `upi://...` QR payloads verbatim (`req.rawPayload`).

## 10. Class and Function Contracts
```dart
class PythonDetectionService {
  Future<EngineHealth> initialize();
  Future<EngineHealth> health();
  Future<DetectionEnvelope> scan({
    required String value,
    required String type,
    String? sender,
    String? requestId,
  });
  Future<void> shutdown();
}
```

## 11. Data and API Contracts
Strict implementation of Contract `v1.0.0` (`docs/architecture/python_flutter_contract.md`).

## 12. Database Changes
None. (Flutter Hive `feed` stores UI metadata only.)

## 13. Security Requirements
No raw message text passed to `AppLogger` in release builds; no arbitrary method names exposed.

## 14. Error Handling
Handle `PlatformException`, `MissingPluginException`, `TimeoutException`, `FormatException` → explicit `DetectionEnvelope(status: error | runtimeUnavailable)`.

## 15. Edge Cases
- Running on non-Android platforms (returns `runtimeUnavailable` cleanly).
- Incompatible `schema_version` major number.
- Devanagari UTF-8 strings.

## 16. Unit Tests
`test/python_detection_service_test.dart` covering all 4 statuses, timeout, malformed JSON, schema mismatch, verbatim score/verdict preservation, and QR raw payload pass-through.

## 17. Integration Tests
Smoke call via `DevRulesHarnessScreen` or debug harness on Android.

## 18. Regression Tests
Re-run `test/python_backend_provider_test.dart`.

## 19. Performance Requirements
Zero UI jank; async futures only; cancel/ignore stale UI responses if user leaves screen.

## 20. Exact Verification Commands
```powershell
flutter analyze lib/data/detection/ test/python_detection_service_test.dart
flutter test test/python_detection_service_test.dart test/python_backend_provider_test.dart
```

## 21. Expected Results
0 analyzer errors; all unit tests pass.

## 22. Output Format
Service API summary, analyzer output, test pass counts.

## 23. Phase Report Contract
Follow Section 13 of `docs/master_project_blueprint.md`.

## 24. Rollback Procedure
Revert `lib/data/detection/` and feature-flag wiring; existing scanner continues unchanged.

## 25. Next Phase Prerequisites
Passing `test/python_detection_service_test.dart` and verified Android smoke scan.

## 26. Non-Negotiable Restrictions
- Do not add independent Dart risk scoring or thresholds.
- Do not swallow errors into `SAFE`.
