# Resource, Knowledge-Base & Model Management

## Knowledge-Base Resources (`digital_kavach_python/knowledge_base/`)

All 5 files are verified UTF-8 JSON with SHA-256 recorded in `digital_kavach_python/PACKAGE_MANIFEST.json`:

| File | Size | SHA-256 | Runtime Consumer |
| :--- | :--- | :--- | :--- |
| `brand_domains.json` | ~15 KB | `2f103f7ec05b7d53c1380684be1cca989cb152bc346d7953012a75d37a022309` | `ThreatIndex.load()`, `brand_impersonation.py` |
| `verified_domains.json` | ~7.3 KB | `032db5cf7a998d4905bf1e2fbc94aa045917d736553cea9238cb4ba6bfa84bdf` | `ThreatIndex.load()` |
| `indian_scam_patterns.json` | ~454 KB | `8f24939bd6c0283151ea94d72e0cdb899e853736d1926e99f901c86fb664469c` | `features/text_features.py`, `scam_patterns.py` |
| `imported_rules_v5_original.json` | ~403 KB | `de2ae1d827a04a8a9de37a24c069f4745b1865dfc6b5109bec14fed5711bec36` | `imported_rule_engine.py` (594 rules) |
| `scam_taxonomy.json` | ~3.2 KB | `3d6b7fd558f0c72b2afe22004b7d2b410939519bd2a42963a3c4cba7643658f9` | Reference taxonomy |

Total KB footprint: **~888 KB** (small and suitable for Android bundling).

## Duplicate Asset Note

The Flutter repo currently also ships `assets/rules.json` (594 rules, `v5.0.0-maximum-500-defense`). Keep it until Phase 09 parity verification passes and Flutter retires its duplicate `RuleEngine` scoring.

## Model Artifacts (`digital_kavach_python/models/saved/`)

| Model | Metadata Committed? | `.joblib` Binary Committed? | Warning in Metadata |
| :--- | :--- | :--- | :--- |
| `message_model` | Yes (`msg-2026-12-14-s42`) | **No** | Majority of Indian-language examples are synthetic |
| `url_model` | Yes (`url-2026-12-14-rf42`) | **No** | Trained on historical PhiUSIIL URLs; signal only |
| `brand_model` | Yes (`brand-2026-12-14-s42`) | **No** | Trained entirely on synthetic `.example` lookalikes |

Rules for provisioning optional `.joblib` binaries in future phases:
1. Never invent, download from untrusted URLs, or load user-supplied `.joblib` files (pickle deserialization is arbitrary code execution).
2. Require matching SHA-256 checksum + matching metadata + matching feature schema (`ML_FEATURES`, 30 URL features).
3. Verify `load_score_calibrator()` hash pinning (`model_sha256`).
4. Keep `rules_only_mode: true` fully functional whenever binaries are absent.

## Android Private Storage Layout (Phase 05 Target)

```text
/data/user/0/com.digitalkavach.app/files/
├── kavach_py/
│   ├── knowledge_base/      # Copied on install/upgrade; SHA-256 verified
│   ├── db/digital_kavach.db # Optional SQLite store (WAL mode, 0600)
│   └── models/              # Empty by default; verified artifacts only
└── models/
    └── gemma-2b-it-cpu-int4.bin  # Existing optional MediaPipe LLM weights
```

## Writable-Path Patch Requirement (Phase 05)

`config/settings.py` runs `mkdir` on `ROOT/data/*`, `ROOT/models/saved`, and `ROOT/reports` at import time. On Android, copy `digital_kavach_python/` or set environment variables (`DK_DB_PATH`) pointing inside `context.filesDir` and guard `mkdir` failures on read-only paths so startup never crashes.
