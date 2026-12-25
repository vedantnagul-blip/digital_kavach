# `digital_kavach_python` — Portable Runtime Integration Package

Self-contained runtime extraction of the authoritative Digital Kavach Python
detection engine (`vedantnagul-blip/digital-kavach` commit
`82f3d4673957d614ed19fcfc1a589beb5dfccc6a`), prepared for future Android/Flutter
integration.

> **Android Runtime Status:** `UNVERIFIED`.
> Desktop Python 3.11.2 tests pass in **rules-only mode** (no `.joblib` model
> binaries are committed upstream). See `PACKAGE_MANIFEST.json` and
> `docs/architecture/android_python_runtime_decision.md`.

## Layout

- `config/` — `settings.py`, `logging_config.py`
- `detection/` — authoritative `RiskEngine`, `MessageDetector`, `URLDetector`,
  `DomainDetector`, `ScamPatternEngine`, `ImportedRuleEngine`,
  `BrandImpersonation` (algorithms preserved verbatim)
- `features/` — `url_features.py`, `domain_features.py`, `text_features.py`
  (`sklearn` training imports made lazy)
- `datasets/preprocessing.py` — offline URL/message normalizer (`tldextract`
  with documented stdlib fallback)
- `database/` — `connection.py`, `models.py`, `repository.py` (`ThreatIndex`
  reads SQLite via stdlib `sqlite3`; SQLAlchemy ORM optional)
- `models/` — `prediction.py` (lazy `joblib`/`numpy`) + metadata JSONs
  (**no `.joblib` binaries included**)
- `knowledge_base/` — all 5 SHA-256-verified JSON resources
- `mobile_bridge/` — versioned JSON adapter (`SCHEMA_VERSION = "1.0.0"`),
  validation schemas, and read-only health reporting
- `tests/test_mobile_bridge.py` — standalone `unittest` suite

## Run standalone tests

```bash
python3 -m unittest discover -s digital_kavach_python/tests -v
```
