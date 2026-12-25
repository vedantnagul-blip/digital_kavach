# Phase 02 — Portable Python Runtime Package (`digital_kavach_python/`)

## 1. Role and Mission
Act as Senior Python Engineer. Maintain and finalize the clean, self-contained runtime extraction `digital_kavach_python/` derived from `vedantnagul-blip/digital-kavach` without altering detection algorithms.

## 2. Context and Source of Truth
- `digital_kavach_python/PACKAGE_MANIFEST.json`
- `digital_kavach_python/DEPENDENCY_COMPATIBILITY.md`
- Upstream Python repo commit `82f3d4673957d614ed19fcfc1a589beb5dfccc6a`

## 3. Previous Phase Reports to Read
- Phase 00 report (`docs/reports/phase_reports.md`).
- Phase 01 report (when adding Android-specific path tweaks).

## 4. Prerequisites
- Audited Python source tree.

## 5. Scope Fence
Strictly `digital_kavach_python/**` only.

## 6. Exact Files to Create
- `digital_kavach_python/{config,detection,database,datasets,features,models,knowledge_base,mobile_bridge,tests}/...`
- `digital_kavach_python/requirements-android.txt`
- `digital_kavach_python/requirements-development.txt`
- `digital_kavach_python/DEPENDENCY_COMPATIBILITY.md`
- `digital_kavach_python/PACKAGE_MANIFEST.json`
- `digital_kavach_python/README.md`

## 7. Exact Files to Modify
- Only the 5 documented packaging adjustments (`detection/__init__.py`, `features/text_features.py`, `models/prediction.py`, `datasets/preprocessing.py`, `database/repository.py`).

## 8. Files That Must Not Be Touched
- Upstream Python repository.
- Detection thresholds, rules, weights, or scoring math in `risk_engine.py`, `message_detector.py`, `url_detector.py`, `domain_detector.py`, `scam_patterns.py`, `imported_rule_engine.py`, `brand_impersonation.py`.
- Flutter `lib/` and `android/`.

## 9. Detailed Technical Requirements
- Include exact runtime import closure only; exclude `app.py`, `main.py`, `scripts/`, `models/training/`, `threat_intelligence/`, raw datasets.
- Keep all 5 KB JSONs verbatim with SHA-256 hashes in `PACKAGE_MANIFEST.json`.
- Keep `.metadata.json` files verbatim; **do not** fabricate `.joblib` binaries or populated `.db` files.
- Verify standalone execution on Python 3.11+ stdlib (`rules_only_mode: true`).

## 10. Class and Function Contracts
Preserve all upstream public signatures unchanged.

## 11. Data and API Contracts
All `knowledge_base/*.json` files must validate as UTF-8 JSON matching upstream SHA-256.

## 12. Database Changes
None. `ThreatIndex` reads SQLite read-only/optionally via stdlib `sqlite3`.

## 13. Security Requirements
No network imports (`requests`, `urllib.request`, `dnspython`, `python-whois`) in runtime closure.

## 14. Error Handling
Missing optional deps (`tldextract`, `sqlalchemy`, `joblib`, `numpy`, `sklearn`) must fail gracefully or report clear errors.

## 15. Edge Cases
- Running on a read-only filesystem (track `config/settings.py` `mkdir()` for Phase 05).
- Multi-part Indian TLDs (`.co.in`, `.gov.in`, `.nic.in`) in stdlib fallback when `tldextract` is absent.

## 16. Unit Tests
`digital_kavach_python/tests/test_mobile_bridge.py` (9 tests).

## 17. Integration Tests
Run upstream `tests/` against `digital_kavach_python/` on a desktop venv with `requirements-development.txt` (optional parity check).

## 18. Regression Tests
Compare `RiskEngine.scan()` output of `digital_kavach_python/` against unmodified upstream repo on identical inputs.

## 19. Performance Requirements
Record desktop test execution duration and package size (~888 KB KB assets).

## 20. Exact Verification Commands
```bash
python3 -m unittest discover -s digital_kavach_python/tests -v
```

## 21. Expected Results
`Ran 9 tests ... OK` (0 failed, 0 skipped).

## 22. Output Format
Manifest summary, file hash count, exact packaging diff summary, test output.

## 23. Phase Report Contract
Update `docs/reports/phase_reports.md` and `PACKAGE_MANIFEST.json`.

## 24. Rollback Procedure
`git revert` package commit.

## 25. Next Phase Prerequisites
Desktop tests pass and `PACKAGE_MANIFEST.json` matches all file hashes.

## 26. Non-Negotiable Restrictions
- Do not modify detection scoring logic.
- Do not mark Android compatibility verified before Phase 01 passes.
- **Current status:** **DESKTOP COMPLETE** (`9/9 pass`, `41` hashed files) / **ANDROID UNVERIFIED**.
