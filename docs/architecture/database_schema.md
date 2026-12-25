# Database & Storage Schema Ownership

## Ownership Matrix (Strict Non-Overlap)

| Store | Owner | Engine / Path | Contents | Contains Raw User Messages? |
| :--- | :--- | :--- | :--- | :--- |
| `digital_kavach.db` | **Python** | SQLite (WAL mode) — `DK_DB_PATH` / app-private `filesDir/kavach_py/` | Threat intelligence, curated domains, optional prediction logs | **No** (`PredictionLog` stores verdict/score/indicators/model_version only) |
| Hive `prefs` | **Flutter** | Hive (`HiveBoxes.prefs`) | Onboarding, locale, theme, Elder Mode, consent, dev overrides | No |
| Hive `cache` | **Flutter** | Hive (`HiveBoxes.cache`) | Hash-keyed verdict cache | Hashed key only |
| Hive `feed` | **Flutter** | Hive (`HiveBoxes.feed`) | Scan activity metadata (`FeedEntry`) | No raw body |
| Hive `queue` | **Flutter** | Hive (`HiveBoxes.queue`) | Pending background scan queue | Transient only |
| Hive `ai_state` | **Flutter** | Hive (`HiveBoxes.aiState`) | Circuit-breaker / budget state | No |
| Hive `recovery` | **Flutter** | Hive (`HiveBoxes.recovery`) | Golden Hour checklists & complaint drafts | User-entered case notes |
| `SharedPreferences` | **Android/Kotlin** | `kavach_sentinel_prefs`, `kavach_sentinel_queue`, `kavach_dedup` | Sentinel allowlist, quiet hours, short flagged preview queue, SHA-256 dedup hashes | Short preview line while queued; delete after drain |

## Python SQLite Schema (`digital_kavach_python/database/models.py`)

All 12 tables declared in `ALL_TABLES`:
1. `datasets` — dataset provenance, licence, SHA-256, record count.
2. `dataset_records` — labelled corpus rows (training/desktop only; **never** bundled on Android).
3. `threat_indicators` — primary scan-time lookup table read by `ThreatIndex.load()` via stdlib `sqlite3`.
4. `verified_domains` — verified/official domains + Tranco rank.
5. `phishing_urls` — verified phishing URLs with evidence URLs.
6. `malware_urls` — malware URLs with threat type & status.
7. `brand_domains` — brand-to-official-domain mapping.
8. `scam_patterns` — pattern definitions with source & confidence.
9. `scam_messages` — message corpus (desktop/training only).
10. `model_versions` — trained model metadata history.
11. `prediction_logs` — privacy-by-design scan log (no raw user text).
12. `update_history` — feed refresh audit trail.

## Important Packaging Reality

- **No pre-populated `digital_kavach.db` exists** in `vedantnagul-blip/digital-kavach` or `digital_kavach_python/`.
- `ThreatIndex.load()` works with **zero database present** by loading `knowledge_base/brand_domains.json` and `knowledge_base/verified_domains.json`.
- `mobile_bridge/health.py:inspect_sqlite_db()` opens SQLite **read-only** (`?mode=ro`), checks `PRAGMA integrity_check`, and reports `populated: false` honestly when empty or missing.
- Never copy `dataset_records` or `scam_messages` onto Android.
- **Note on `config/settings.py`:** On import, upstream `config/settings.py` calls `mkdir(parents=True, exist_ok=True)` for `data/*`, `models/saved`, and `reports/`. Phase 05 **must** redirect writable paths into Android `context.filesDir` (via `DK_DB_PATH` and a writable root override) before running on read-only APK asset locations.
