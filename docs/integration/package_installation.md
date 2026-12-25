# Package Installation (`digital_kavach_python/`)

## Desktop Verification (Pure Python 3.11+ Stdlib)
```bash
python3 -m unittest discover -s digital_kavach_python/tests -v
```
Expected: `Ran 9 tests ... OK` (rules-only mode, `ml_inference_enabled: false`).

## Desktop Full Optional Setup
```bash
python3 -m venv .venv
source .venv/bin/activate   # PowerShell: .\.venv\Scripts\Activate.ps1
pip install -r digital_kavach_python/requirements-development.txt
```

## Android Integration Location (Pending Phase 01)
Do **not** move `digital_kavach_python/` into `android/app/src/main/python/` until Phase 01 confirms Chaquopy compatibility with AGP `8.7.3`, Gradle `8.12`, Kotlin `2.1.0`, and `minSdk 26`. Once approved, point Chaquopy's `sourceSets` at `digital_kavach_python/` (or copy only runtime subdirectories, excluding `tests/`).
