# Phase 03 — Python Mobile Adapter & Contract Freeze (`v1.0.0`)

## 1. Role and Mission
Act as API Architect + Senior Python Engineer. Harden and freeze `digital_kavach_python/mobile_bridge/` and `docs/architecture/python_flutter_contract.md` (`SCHEMA_VERSION = "1.0.0"`).

## 2. Context and Source of Truth
- `docs/architecture/python_flutter_contract.md`
- `digital_kavach_python/mobile_bridge/{__init__,schemas,health,adapter}.py`

## 3. Previous Phase Reports to Read
- Phase 02 report.

## 4. Prerequisites
- Passing `digital_kavach_python/tests/test_mobile_bridge.py`.

## 5. Scope Fence
`digital_kavach_python/mobile_bridge/**`, `digital_kavach_python/tests/**`, `docs/architecture/python_flutter_contract.md`, and optionally aligning `python_api/api.py`.

## 6. Exact Files to Create
- Additional contract fixture JSONs under `digital_kavach_python/tests/fixtures/` (if expanding parity corpus).

## 7. Exact Files to Modify
- `mobile_bridge/schemas.py`, `mobile_bridge/adapter.py`, `mobile_bridge/health.py` (only for additive bug fixes prior to freeze).
- `docs/architecture/python_flutter_contract.md` (mark `FROZEN`).

## 8. Files That Must Not Be Touched
- `digital_kavach_python/detection/**`, `features/**`, `knowledge_base/**`.

## 9. Detailed Technical Requirements
- Enforce strict `schema_version` major-version check.
- Enforce exact length limits (`auto=50k`, `message=50k`, `url=8192`, `qr=50k`, `domain=255`, `sender=256`).
- Guarantee `result` is verbatim `RiskResult.as_dict()`.
- Guarantee status discriminator cleanly separates `ok`, `incomplete`, `runtime_unavailable`, `error`.
- Ensure `health()` checks KB SHA-256 against manifest hashes (optional check parameter) and reports `ml_inference_enabled` truthfully.

## 10. Class and Function Contracts
- `MobileDetectionAdapter.initialize() -> dict[str, Any]`
- `MobileDetectionAdapter.shutdown() -> None`
- `MobileDetectionAdapter.health() -> dict[str, Any]`
- `MobileDetectionAdapter.health_json() -> str`
- `MobileDetectionAdapter.scan(raw_request: dict[str, Any]) -> BridgeResponse`
- `MobileDetectionAdapter.scan_json(request_json: str) -> str`

## 11. Data and API Contracts
Frozen JSON schema `v1.0.0` documented in `docs/architecture/python_flutter_contract.md`.

## 12. Database Changes
None.

## 13. Security Requirements
- Never expose `eval`/`exec`/arbitrary import calls.
- Never log raw `value` in exception strings.

## 14. Error Handling
Verify malformed JSON, wrong types, oversized inputs, missing KB, and injected engine exceptions all yield `result = null` and non-null `error`.

## 15. Edge Cases
- `ERROR_HANDLED` inside `matched_indicators` → `status = "incomplete"`.
- Null / empty `sender`, Unicode/emoji/RTL characters.

## 16. Unit Tests
Expand `test_mobile_bridge.py` with mocked raising engine + fixture snapshot checks.

## 17. Integration Tests
Verify `scan_json()` round-trip matches `python_api/api.py` `RiskResult` keys exactly.

## 18. Regression Tests
Re-run full `unittest` suite.

## 19. Performance Requirements
Verify warm `scan_json()` overhead (`adapter` wrapper < 2 ms above raw `RiskEngine.scan()`).

## 20. Exact Verification Commands
```bash
python3 -m unittest discover -s digital_kavach_python/tests -v
```

## 21. Expected Results
100% pass; contract tagged `v1.0.0-frozen`.

## 22. Output Format
Contract diff (if any), schema checksum, test counts.

## 23. Phase Report Contract
Follow Section 13 of `docs/master_project_blueprint.md`.

## 24. Rollback Procedure
Revert contract modifications; do not break existing `v1.0.0` fields.

## 25. Next Phase Prerequisites
Frozen `v1.0.0` contract required before Phases 04 & 06 begin.

## 26. Non-Negotiable Restrictions
- Do not modify `RiskEngine` verdict semantics.
- Do not turn any failure into `SAFE`.
