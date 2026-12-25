# Phase 05 — Resources, Private Storage, SQLite & Optional Models

## 1. Role and Mission
Act as Database & Mobile Storage Architect. Implement safe, integrity-verified provisioning of `knowledge_base/*.json`, private writable SQLite paths, and optional hash-verified `.joblib` model slot inside Android `context.filesDir`.

## 2. Context and Source of Truth
- `docs/architecture/database_schema.md`
- `docs/architecture/resource_management.md`
- `digital_kavach_python/PACKAGE_MANIFEST.json`
- `digital_kavach_python/config/settings.py`

## 3. Previous Phase Reports to Read
- Phase 01, Phase 02, and Phase 04 reports.

## 4. Prerequisites
- Working `PythonBridge.kt` from Phase 04.

## 5. Scope Fence
Resource extraction, SHA-256 verification, writable-path setup for Python `settings.py`, and read-only SQLite health reporting.

## 6. Exact Files to Create
- `android/app/src/main/kotlin/com/digitalkavach/app/PythonResourceInstaller.kt`

## 7. Exact Files to Modify
- `digital_kavach_python/config/settings.py` (guard `mkdir` on read-only paths; honor `DK_KB_DIR`, `DK_MODELS_DIR`, `DK_DB_PATH`).
- `android/app/src/main/kotlin/com/digitalkavach/app/PythonBridge.kt` (run installer before `initialize()`).

## 8. Files That Must Not Be Touched
- `lib/data/local/hive_boxes.dart` (do not mix threat-intel DB into Hive).
- `digital_kavach_python/knowledge_base/*.json` (verbatim hashes only).
- `models/saved/*.metadata.json`.

## 9. Detailed Technical Requirements
- Extract all 5 KB JSONs into `filesDir/kavach_py/knowledge_base/` on first launch or manifest version change (atomic write via temp file + rename).
- Verify SHA-256 of every extracted KB file against `PACKAGE_MANIFEST.json`.
- Create private directory `filesDir/kavach_py/db/` and `filesDir/kavach_py/models/` (empty by default).
- Guard `config/settings.py` so read-only APK paths never raise `PermissionError` on import.
- Never load `.joblib` files unless SHA-256 matches a trusted pinned manifest AND user-supplied paths are rejected.

## 10. Class and Function Contracts
```kotlin
object PythonResourceInstaller {
    fun ensureInstalled(context: Context): InstallStatus
}
```

## 11. Data and API Contracts
`health()` reports exact `knowledge_base.files[*].sha256`, `database.integrity`, `database.populated`, `models.ml_inference_enabled`.

## 12. Database Changes
SQLite remains empty/optional unless an operator-verified `digital_kavach.db` is provisioned; **no** training corpus tables (`dataset_records`, `scam_messages`) shipped on Android.

## 13. Security Requirements
- Atomic replacement prevents half-written corrupt JSONs.
- Path traversal blocked when resolving model/KB names.
- App-private `MODE_PRIVATE` storage only.

## 14. Error Handling
Corrupt/missing KB after install → `health.status = "unavailable"`, `scan()` returns `runtime_unavailable` (never `SAFE`).

## 15. Edge Cases
- Low disk space during extraction.
- App upgrade replacing older KB hash.
- Re-running installer when files already match manifest (skip I/O).

## 16. Unit Tests
Test manifest SHA-256 verification and atomic replacement logic; re-run `digital_kavach_python/tests/test_mobile_bridge.py`.

## 17. Integration Tests
Test fresh install, repeat launch, simulated KB tampering, and upgrade on emulator/device.

## 18. Regression Tests
Verify Hive boxes (`prefs`, `feed`, `recovery`) remain untouched.

## 19. Performance Requirements
Skip re-copy on unchanged version; record first-launch copy duration (< 250 ms target for ~888 KB).

## 20. Exact Verification Commands
```bash
python3 -m unittest discover -s digital_kavach_python/tests -v
```
Plus Android instrumented test verifying `filesDir/kavach_py/knowledge_base/`.

## 21. Expected Results
All 5 KB JSONs verified by SHA-256; `database.populated == false` and `models.ml_inference_enabled == false` reported truthfully when absent.

## 22. Output Format
Storage layout dump, SHA-256 check logs, install timing.

## 23. Phase Report Contract
Follow Section 13 of `docs/master_project_blueprint.md`.

## 24. Rollback Procedure
Delete `filesDir/kavach_py/` on reinstall and revert `PythonResourceInstaller.kt` + `settings.py` edit.

## 25. Next Phase Prerequisites
Verified KB installation and `health().status == "ready"` on Android.

## 26. Non-Negotiable Restrictions
- Do not fabricate `.joblib` binaries or threat-intel rows.
- Do not duplicate threat-intel data in Hive.
