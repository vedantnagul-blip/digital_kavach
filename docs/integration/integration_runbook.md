# Integration Runbook

Two supported workflows exist during the transition:

## Workflow A — Interim FastAPI Bridge (Working Today)

See [`python_api/README.md`](../../python_api/README.md).
1. Terminal 1 (PowerShell, Python 3.11+ `.venv` active):
   ```powershell
   .\third_party\digital_kavach_python\.venv\Scripts\Activate.ps1
   python -m pip install -r .\python_api\requirements-api.txt
   $env:KAVACH_PYTHON_ROOT = "E:\digital_kavach\third_party\digital_kavach_python"
   $env:KAVACH_API_KEY = "dev-secret"
   python -m uvicorn api:app --app-dir .\python_api --host 0.0.0.0 --port 8000
   ```
2. Terminal 2:
   ```powershell
   flutter run --dart-define=KAVACH_PY_API_URL=http://10.0.2.2:8000 --dart-define=KAVACH_PY_API_KEY=dev-secret
   ```

## Workflow B — Portable `digital_kavach_python/` Package (Target Offline Integration)

1. Verify desktop package tests pass:
   ```bash
   python3 -m unittest discover -s digital_kavach_python/tests -v
   ```
2. Execute Phase 01 feasibility proof (Chaquopy on AGP `8.7.3` / Kotlin `2.1.0` / `minSdk 26`).
3. Follow Phases 04–12 sequentially — do **not** skip ahead of a failed prerequisite.
