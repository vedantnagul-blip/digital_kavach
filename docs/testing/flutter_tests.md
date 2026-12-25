# Flutter Unit & Widget Tests

## Existing Tests
- `test/widget_test.dart` — phase 02 sanity test.
- `test/python_backend_provider_test.dart` — tests interim HTTP `PythonBackendProvider`, `PythonEngineConfig`, `VerdictLevelX.fromWire('UNVERIFIED') -> amber`, QR `rawPayload`, `x-api-key`, Tier-1 `RED` preservation, and non-200 HTTP `AiProviderException`.

## Planned Tests (Phases 06–07)
- `test/python_detection_service_test.dart` — mocked MethodChannel covering `ok`, `incomplete`, `runtime_unavailable`, `error`, timeout, schema mismatch, and verbatim preservation of Python `risk_score`, `verdict`, `confidence`.
- Widget tests for `ScanResultScreen` (`UNVERIFIED` banner, `runtime_unavailable` retry card, `dimensions` breakdown) and `HealthCenterScreen` (`rules_only_mode` indicator).
- Regression tests ensuring Recovery Copilot, Family Shield, onboarding, and 10-language l10n continue rendering cleanly.

## Run Command
```powershell
flutter test test/python_backend_provider_test.dart
```

> **Note:** Observed on the developer's Windows machine, `C:\flutter sdk\flutter_windows_3.22.2-stable\flutter\packages\flutter_test\` had local file corruption. Repair with `git -C "C:\flutter sdk\flutter_windows_3.22.2-stable\flutter" checkout -- packages/flutter_test` before running `flutter test`.
