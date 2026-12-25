# Phase 07 — Flutter Screen Integration

## 1. Role and Mission
Act as Senior Flutter UI/UX Engineer. Connect existing Flutter screens to `PythonDetectionService` while preserving the existing Material theme, Elder Mode, TTS, and 10-language localization.

## 2. Context and Source of Truth
- `lib/core/router/app_router.dart`
- `lib/features/scanner/scanner_screen.dart`
- `lib/features/scanner/scan_result_screen.dart`
- `lib/features/scanner/verdict_card.dart`
- `lib/features/sentinel/health/health_center_screen.dart`
- `lib/features/settings/settings_screen.dart`

## 3. Previous Phase Reports to Read
- Phase 06 report.

## 4. Prerequisites
- Passing `PythonDetectionService` unit tests and Android smoke test.

## 5. Scope Fence
UI binding and state rendering only. Zero changes to Python detection logic or Recovery/Family flows.

## 6. Exact Files to Create
- Small reusable status banner widget (if needed) under `lib/features/scanner/widgets/`.

## 7. Exact Files to Modify
- `lib/features/scanner/scanner_screen.dart` (loading, empty, runtime-unavailable, invalid-input states).
- `lib/features/scanner/scan_result_screen.dart` / `verdict_card.dart` (render `UNVERIFIED`, `dimensions` breakdown, `evidence_sources`, `model_version`, disclaimers, Python `recommended_action`).
- `lib/features/sentinel/health/health_center_screen.dart` (display Python runtime, KB SHA-256 status, `rules_only_mode` / `ml_inference_enabled`, DB populated flag).
- `lib/features/settings/settings_screen.dart` (read-only engine status summary).

## 8. Files That Must Not Be Touched
- `lib/features/recovery/**`, `lib/features/family/**`, `lib/features/onboarding/**`, `digital_kavach_python/**`.

## 9. Detailed Technical Requirements
- Preserve existing design tokens (`AppColors`, `AppSpacing`, `AppRadius`, `ElderModeScope`).
- Display `UNVERIFIED` clearly (amber warning — **never** green checkmark).
- Display `runtime_unavailable` with actionable Retry button.
- Show explicit disclaimer: *"Low risk score is not a guarantee of safety."*
- Show truthful `Rules-only mode` badge when `ml_inference_enabled == false`.

## 10. Class and Function Contracts
Consume `DetectionEnvelope` from Phase 06 directly without modifying `risk_score`, `verdict`, or `confidence`.

## 11. Data and API Contracts
Contract `v1.0.0` verbatim.

## 12. Database Changes
None (keep saving metadata-only `FeedEntry` to Hive `feed`).

## 13. Security Requirements
- Never auto-open scanned URLs on tap without explicit user confirmation warning.
- Do not display raw exception stack traces to end users.

## 14. Error Handling
Handle all 4 `DetectionStatus` states explicitly with accessible labels and TTS-friendly text.

## 15. Edge Cases
- Large Elder Mode font scaling (no overflow).
- Dark mode contrast for `UNVERIFIED` badge.
- Rapid double-tap on Scan button (disable while loading).

## 16. Unit Tests
Widget tests for `VerdictCard` (`SCAM`, `SUSPICIOUS`, `UNVERIFIED`, `SAFE`, `runtime_unavailable`) and `HealthCenterScreen` (`rules_only_mode`).

## 17. Integration Tests
Manual/automated walkthrough: paste message → scan → result → history; QR scan → raw `upi://` → result; OCR image → result; Health Center status.

## 18. Regression Tests
Verify Recovery Copilot, Family Shield, onboarding, theme toggle, Elder Mode, and language switch still work.

## 19. Performance Requirements
60 fps scrolling on `ScanResultScreen`; no synchronous I/O in `build()`.

## 20. Exact Verification Commands
```powershell
flutter analyze lib/features/scanner/ lib/features/sentinel/health/ lib/features/settings/
flutter test
```

## 21. Expected Results
0 analyzer errors; all widget & unit tests pass; screenshots verified in light/dark/Elder Mode.

## 22. Output Format
Modified screen list, UI state matrix, analyzer & test results.

## 23. Phase Report Contract
Follow Section 13 of `docs/master_project_blueprint.md`.

## 24. Rollback Procedure
Revert UI commits; leave Phase 06 service intact.

## 25. Next Phase Prerequisites
All screens handle all 4 statuses without ever showing `SAFE` on error.

## 26. Non-Negotiable Restrictions
- Do not alter Python verdicts/scores in widgets.
- Do not remove existing screens, TTS, Elder Mode, or l10n.
