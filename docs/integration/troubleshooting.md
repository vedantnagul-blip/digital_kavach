# Troubleshooting

| Symptom | Root Cause | Fix |
| :--- | :--- | :--- |
| `ASGI 'lifespan' protocol appears unsupported` + HTTP 500 | `fastapi` missing in the active `.venv` (installed globally instead) | Activate `.venv` and run `python -m pip install -r .\python_api\requirements-api.txt` |
| `WinError 10048` on port `8000` | Previous `uvicorn` process still bound | `Get-NetTCPConnection -LocalPort 8000 \| ForEach-Object { Stop-Process -Id $_.OwningProcess -Force }` |
| `Unable to connect to the remote server` | Terminal 1 server isn't running or emulator used `localhost` | Keep Terminal 1 running; use `10.0.2.2` on Android emulator or PC LAN IP on phone |
| `Error: The getter 'ApiKeys' isn't defined` | Empty `lib/core/utils/api_keys.dart` | Pull branch commit `2c59f47` or newer |
| `flutter test` fails inside `packages/flutter_test/lib/src/` | Corrupted local Flutter SDK files | `git -C "<flutter_sdk_path>" checkout -- packages/flutter_test` |
| `status: "runtime_unavailable"` from `MobileDetectionAdapter` | Missing/corrupt KB JSON in `knowledge_base/` | Verify all 5 files and SHA-256 against `PACKAGE_MANIFEST.json` |
| `ml_inference_enabled: false` in `health()` | Expected when `.joblib` binaries are not provisioned | Rules-only mode is active; do not fabricate model files |
| `Could not import detection.risk_engine` | `KAVACH_PYTHON_ROOT` unset or wrong folder | Set `KAVACH_PYTHON_ROOT` to the directory containing `detection\risk_engine.py` |
