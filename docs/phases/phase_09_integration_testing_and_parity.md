# Phase 09 — Integration Testing & Desktop-Android Parity

## 1. Role and Mission
Act as QA Architect. Execute the complete desktop-vs-Android functional parity suite and full Flutter regression suite. Only **after** parity passes may duplicate Dart `RuleEngine` scoring be retired.

## 2. Context and Source of Truth
- `docs/testing/parity_tests.md`
- `docs/testing/android_integration_tests.md`
- `docs/testing/flutter_tests.md`
- `docs/testing/test_strategy.md`

## 3. Previous Phase Reports to Read
- Phases 06, 07, and 08 reports.

## 4. Prerequisites
- Security hardening complete; Android app running offline via `PythonBridge.kt`.

## 5. Scope Fence
Parity test harness, execution reports, and (only after 100% parity pass) optional controlled retirement of duplicate Dart `RuleEngine` scoring.

## 6. Exact Files to Create
- `digital_kavach_python/tests/parity_corpus.json` (>= 60 labelled deterministic parity cases — **not** claimed as independent real-world validation).
- `docs/reports/phase_09_parity_results.md`

## 7. Exact Files to Modify
- Only bug fixes required to achieve parity, plus removing duplicate Dart scoring in `lib/data/ai/ai_router.dart` after explicit sign-off.

## 8. Files That Must Not Be Touched
- Recovery Copilot, Family Shield, Firebase Functions, onboarding, l10n.

## 9. Detailed Technical Requirements
- Run all >= 60 corpus entries on (a) desktop `digital_kavach_python/` and (b) Android device via `PythonBridge.kt`.
- Compare `status`, `result.verdict`, `result.risk_score`, `result.confidence`, `result.dimensions`, and `matched_indicators[].id` (ignore `timestamp`, `duration_ms`).
- Run full Flutter unit/widget regression suite.
- Clearly state in report that **functional parity != real-world detection accuracy**.

## 10. Class and Function Contracts
No breaking changes to Contract `v1.0.0`.

## 11. Data and API Contracts
Contract `v1.0.0` verbatim.

## 12. Database Changes
None.

## 13. Security Requirements
Use synthetic/public test strings only in `parity_corpus.json` (zero personal messages or PII).

## 14. Error Handling
Document any discrepancy with root cause (e.g., `tldextract` vs fallback suffix difference, Unicode normalization).

## 15. Edge Cases
- Devanagari NFC vs NFKC, bare URLs without scheme, UPI URIs with collect/note parameters, malformed JSON, unknown `.example` URLs.

## 16. Unit Tests
Full `digital_kavach_python/tests/` + `flutter test`.

## 17. Integration Tests
Full checklist from `docs/testing/android_integration_tests.md`.

## 18. Regression Tests
Verify Sentinel Mode (`KavachSentinelService`), Share intake, OCR, QR camera, Recovery PDF, Family Shield pairing, TTS, Elder Mode, 10 languages.

## 19. Performance Requirements
Record median/p95 scan latency across the 60-case corpus.

## 20. Exact Verification Commands
```bash
python3 -m unittest discover -s digital_kavach_python/tests -v
flutter test
```
Plus Android parity test runner.

## 21. Expected Results
100% parity (0 mismatches on verdict, risk_score, confidence, indicators).

## 22. Output Format
Summary table: total/passed/failed/skipped per suite + discrepancy log.

## 23. Phase Report Contract
Follow Section 13 of `docs/master_project_blueprint.md`.

## 24. Rollback Procedure
Keep `lib/data/rules/rule_engine.dart` recoverable in Git history if retiring duplicate scoring causes regression.

## 25. Next Phase Prerequisites
100% parity pass + 0 open P0/P1 regressions.

## 26. Non-Negotiable Restrictions
- Do not present `parity_corpus.json` as independent scam-detection accuracy evidence.
- Do not fabricate test results.
