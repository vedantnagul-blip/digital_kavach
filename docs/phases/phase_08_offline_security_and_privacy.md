# Phase 08 — Offline Security & Privacy Hardening

## 1. Role and Mission
Act as Application Security Specialist. Verify and harden offline operation, privacy-by-design logging, Android manifest/backup rules, input validation, and artifact integrity checks across Flutter, Kotlin, and Python.

## 2. Context and Source of Truth
- `docs/architecture/security_architecture.md`
- `android/app/src/main/AndroidManifest.xml`
- `android/app/src/debug/AndroidManifest.xml`
- `digital_kavach_python/mobile_bridge/{adapter,health,schemas}.py`

## 3. Previous Phase Reports to Read
- Phases 04, 05, 06, and 07 reports.

## 4. Prerequisites
- End-to-end screen integration working offline.

## 5. Scope Fence
Security/privacy configuration, logging audit, backup exclusions, and security tests only.

## 6. Exact Files to Create
- `android/app/src/main/res/xml/backup_rules.xml` & `data_extraction_rules.xml` (exclude private detection DB/temp files from cloud backup if absent).
- Security test additions in `digital_kavach_python/tests/`.

## 7. Exact Files to Modify
- `android/app/src/main/AndroidManifest.xml` (bind backup rules; verify zero unneeded permissions; verify NO `usesCleartextTraffic="true"`).
- Any log statements found leaking raw message text, URLs, or API keys.

## 8. Files That Must Not Be Touched
- Detection algorithms/thresholds unless fixing a verified security defect (with regression test).

## 9. Detailed Technical Requirements
- Audit all `AppLogger`, `Log.d`/`Log.w`, and Python `log.*` calls to ensure zero raw message/URL content is logged in release builds.
- Confirm zero outbound network sockets are opened during Airplane Mode and online scans.
- Confirm path-traversal protection on model/KB loading.
- Confirm SHA-256 verification fails closed if a KB file is tampered with.
- Confirm interim `python_api/api.py` (if retained for dev) is excluded from release APK requirements.
- Verify no secrets or API keys exist anywhere in Git history of modified files.

## 10. Class and Function Contracts
No breaking changes to Contract `v1.0.0`.

## 11. Data and API Contracts
Contract `v1.0.0` preserved.

## 12. Database Changes
Confirm `PredictionLog` stores zero raw user text; verify file permissions are app-private (`0600`).

## 13. Security Requirements
Complete checklist in `docs/architecture/security_architecture.md`.

## 14. Error Handling
Verify tampered KB, oversized input, malicious URI (`javascript:`, `file://`, huge percent-encoding), and null bytes fail safely.

## 15. Edge Cases
- Regex stress inputs near 50,000 chars (document latency; verify no crash/OOM).
- Backup/restore exclusion rules on Android 12+ (`dataExtractionRules`).

## 16. Unit Tests
Add negative security tests (oversized payloads, traversal model name, tampered KB hash).

## 17. Integration Tests
Verify release manifest merged output contains no `usesCleartextTraffic="true"`.

## 18. Regression Tests
Re-run Python package tests + Flutter tests.

## 19. Performance Requirements
Ensure worst-case 50k input completes within timeout without ANR.

## 20. Exact Verification Commands
```bash
python3 -m unittest discover -s digital_kavach_python/tests -v
grep -rn "usesCleartextTraffic" android/app/src/main/
```

## 21. Expected Results
Zero raw-text leaks, zero cleartext in release manifest, zero unverified `.joblib` loads, all negative security tests pass.

## 22. Output Format
Completed security checklist with pass/fail/residual-risk rows.

## 23. Phase Report Contract
Follow Section 13 of `docs/master_project_blueprint.md`.

## 24. Rollback Procedure
Revert manifest/xml changes cleanly via `git revert`.

## 25. Next Phase Prerequisites
All critical/high security findings resolved or formally accepted.

## 26. Non-Negotiable Restrictions
- Do not claim formal security/regulatory certification.
- Do not log raw user messages or OTPs.
