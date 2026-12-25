# Android Integration Tests (Phases 01, 04, 05, 08)

Executed on an Android emulator or physical device (API `26`–`36`, `arm64-v8a` minimum).

## Mandatory Test Cases
1. **Offline cold init:** Enable Airplane Mode → launch app → call `health()` → expect `status = "ready"`, `engine_initialized = true`, `knowledge_base.ok = true`.
2. **Thread safety / ANR freedom:** Execute 10 back-to-back scans while scrolling UI → zero ANRs and zero main-thread disk/Python work.
3. **Storage provisioning:** Fresh install copies all 5 KB JSONs into `filesDir/kavach_py/knowledge_base/` and verifies SHA-256; repeat launch skips unnecessary copy.
4. **Upgrade safety:** Simulate app update with modified manifest hash → stale KB replaced cleanly without corrupting Hive or SQLite.
5. **Lifecycle recovery:** Trigger `adapter.shutdown()` / memory pressure → next scan re-initializes and succeeds.
6. **Corrupt KB fail-safe:** Rename one KB JSON in debug test → `health()` reports `unavailable`; `scan()` returns `runtime_unavailable` (never `SAFE`).
7. **ML truthfulness:** Without `.joblib` binaries, UI shows rules-only mode.
8. **Sentinel coexistence:** `KavachSentinelService` notification triage still works alongside Python bridge.
