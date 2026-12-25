# Rollback Procedure

## Per-Phase Rollback
1. Record the starting commit before beginning each phase in `docs/reports/phase_reports.md`.
2. If a phase fails its verification gate:
   - Do **not** proceed to dependent phases.
   - Revert only the failed phase commit(s): `git revert <commit>` (or switch back to the recorded tag/commit on your working branch).
   - Keep `digital_kavach_python/PACKAGE_MANIFEST.json` and `docs/reports/phase_reports.md` updated with the failure reason.

## Interim FastAPI Bridge Rollback
If reverting the interim HTTP bridge (`python_api/` + `PythonBackendProvider`):
- App automatically operates in offline Tier-1 / Gemma mode whenever `KAVACH_PY_API_URL` is unset (zero runtime breakage).

## Android Embedded Runtime Rollback (Post-Phase 04)
- Remove the Chaquopy plugin block from `android/settings.gradle.kts` and `android/app/build.gradle.kts`.
- Remove `PythonBridge.kt` registration from `MainActivity.kt`.
- Keep Flutter's existing `RuleEngine` untouched until Phase 09 parity passes so rollback always restores a working scanner.

## Data Safety
- Never delete user Hive boxes (`prefs`, `recovery`, `feed`) during a detection-engine rollback.
- Back up `digital_kavach.db` before schema migrations or threat-intel updates.
