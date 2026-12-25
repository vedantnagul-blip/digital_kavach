# Python Portable Package Tests (`digital_kavach_python/`)

## Command
```bash
python3 -m unittest discover -s digital_kavach_python/tests -v
```

## Covered Cases (`tests/test_mobile_bridge.py`)
1. `test_initialize_and_health_truthfulness` — verifies `schema_version = 1.0.0`, all 5 KB JSONs valid + SHA-256 present, `ml_inference_enabled = false`, `rules_only_mode = true`, `android_runtime_verified = false`.
2. `test_message_scan_kyc_otp_flags_non_safe` — verifies real `RiskEngine` returns `SUSPICIOUS`/`SCAM` with non-zero score and required keys (`matched_indicators`, `dimensions`, `recommended_action`).
3. `test_unicode_hindi_marathi_messages` — verifies Devanagari round-trips cleanly through `to_json()` without crashes.
4. `test_url_scan_unknown_returns_unverified_not_safe` — verifies unknown URL never returns `SAFE`.
5. `test_auto_scan_and_qr_upi_payload` — verifies `auto` URL detection and `upi://pay?...` parsing.
6. `test_domain_scan` — verifies `scan_domain()` dispatch.
7. `test_invalid_inputs_never_return_safe` — verifies blank, non-string, unsupported type, oversized URL (`>8192`), incompatible major schema version, and malformed JSON return `status = "error"` and `result = null`.
8. `test_missing_kb_reports_runtime_unavailable` — verifies missing KB returns `runtime_unavailable` instead of crashing or emitting `SAFE`.
9. `test_sqlite_health_inspection` — verifies read-only SQLite `PRAGMA integrity_check` and row counting.

## Latest Verified Result
- Date: `2026-12-25` | Python: `3.11.2` | **Ran 9 tests in 0.320s — OK (0 failed, 0 skipped)**
- Sample smoke scan verdict: `SCAM`, score `90.0`.
