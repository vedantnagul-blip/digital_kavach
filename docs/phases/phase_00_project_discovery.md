# Phase 00 — Project Discovery & Source Audit

## 1. Role and Mission
Act as Principal Architect. Audit both actual repositories (`vedantnagul-blip/digital_kavach` Flutter app and `vedantnagul-blip/digital-kavach` Python engine) with zero assumptions.

## 2. Context and Source of Truth
- `docs/master_project_blueprint.md`
- `docs/reports/initial_source_audit.md` (already completed baseline)

## 3. Previous Phase Reports to Read
- None (entry phase).

## 4. Prerequisites
- Read access to Flutter repo and Python repo (or supplied `digital-kavach-main (4).zip`).

## 5. Scope Fence
Read-only audit + documentation only. Zero production source edits.

## 6. Exact Files to Create
- `docs/reports/initial_source_audit.md`
- `docs/reports/feature_preservation_matrix.md`
- `docs/reports/dependency_compatibility.md`
- `docs/reports/risk_register.md`

## 7. Exact Files to Modify
- `docs/reports/phase_reports.md` (append Phase 00 block).

## 8. Files That Must Not Be Touched
- All files under `lib/`, `android/`, `functions/`, `assets/`, and the upstream Python repository.

## 9. Detailed Technical Requirements
- Run AST import-closure audit starting from `detection/risk_engine.py`, `detection/domain_detector.py`, `models/prediction.py`, `database/repository.py`, `config/settings.py`.
- Inventory all Flutter screens, routes (`lib/core/router/app_router.dart`), Kotlin files (`android/app/src/main/kotlin/com/digitalkavach/app/`), Hive boxes (`lib/data/local/hive_boxes.dart`), and Gradle/Kotlin/AGP versions.
- Confirm absence/presence of `.joblib` binaries and populated SQLite DB files.
- Flag duplicate detection engines (`FastRuleEngine.kt`, Dart `RuleEngine`, Python `RiskEngine`).

## 10. Class and Function Contracts
Record exact signatures of `RiskEngine`, `RiskResult`, `ThreatIndex`, `AiRouter`, `ScannerService`, `Verdict`, `SentinelBridge`.

## 11. Data and API Contracts
Record exact `RiskResult.as_dict()` keys and `Verdict` fields; highlight `UNVERIFIED` fail-safe requirement.

## 12. Database Changes
None.

## 13. Security Requirements
Verify no secrets committed; never copy raw private datasets or user messages into reports.

## 14. Error Handling
Explicitly record missing inputs (e.g., if ZIP is absent, record exact GitHub commit audited).

## 15. Edge Cases
- Discontinued packages (`flutter_gemma: 0.2.0`).
- Empty stubs (`lib/core/utils/api_keys.dart` prior to `2c59f47`).
- Duplicate rule files (`assets/rules.json` vs `imported_rules_v5_original.json`).

## 16. Unit Tests
None (audit phase).

## 17. Integration Tests
None (audit phase).

## 18. Regression Tests
Verify `git status` shows zero changes to source code.

## 19. Performance Requirements
Record file counts and KB JSON sizes (~888 KB).

## 20. Exact Verification Commands
```bash
git rev-parse HEAD
find lib android/app/src/main/kotlin -type f | sort
python3 -m unittest --help
```

## 21. Expected Results
All 4 audit reports written with real paths, versions, and commit hashes.

## 22. Output Format
Concise executive summary + links to all 4 report files.

## 23. Phase Report Contract
Record status, starting/ending commits, audited SHAs, deviations, and Phase 01 prerequisites in `docs/reports/phase_reports.md`.

## 24. Rollback Procedure
`git revert` documentation commit if inaccurate.

## 25. Next Phase Prerequisites
Phase 01 requires confirmed AGP `8.7.3`, Gradle `8.12`, Kotlin `2.1.0`, `compileSdk = 36`, `minSdk = 26`, and Python `3.11+` runtime closure.

## 26. Non-Negotiable Restrictions
- Do not fabricate missing files, binaries, or test results.
- Do not modify application code.
- **Current status:** **COMPLETE** (see `docs/reports/initial_source_audit.md`).
