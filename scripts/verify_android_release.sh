#!/usr/bin/env bash
# Digital Kavach — Local Android Verification & Release Script (macOS/Linux/CI)
# Usage: bash scripts/verify_android_release.sh [--release]
set -euo pipefail

BUILD_RELEASE=0
if [[ "${1:-}" == "--release" ]]; then
  BUILD_RELEASE=1
fi

echo "=== [1/6] Python Unit Tests & Parity Baseline ==="
python3 -m unittest discover -s digital_kavach_python/tests -v

echo "=== [2/6] Verify PACKAGE_MANIFEST.json SHA-256 ==="
python3 -c "import hashlib, json; from pathlib import Path; p=Path('digital_kavach_python'); a=Path('android/app/src/main/assets/kavach_py'); m=json.loads((a/'PACKAGE_MANIFEST.json').read_text()); bad=[k for k,v in m['file_sha256'].items() if hashlib.sha256((p/k).read_bytes()).hexdigest()!=v]; kb_bad=[k for k,v in m['file_sha256'].items() if k.startswith('knowledge_base/') and hashlib.sha256((a/k).read_bytes()).hexdigest()!=v]; print('pkg_mismatches:', len(bad), 'asset_kb_mismatches:', len(kb_bad)); assert not bad and not kb_bad"

echo "=== [3/6] Flutter Static Analysis ==="
flutter analyze

echo "=== [4/6] Flutter Unit & Contract Parity Tests ==="
flutter test test/python_detection_service_test.dart test/python_parity_golden_test.dart

echo "=== [5/6] Debug APK Build ==="
flutter build apk --debug

if [[ "$BUILD_RELEASE" -eq 1 ]]; then
  echo "=== [6/6] Release AAB + ARM64 Size Analysis ==="
  flutter build appbundle --release
  flutter build apk --analyze-size --target-platform android-arm64
else
  echo "=== [6/6] Skipped Release AAB (pass --release to build) ==="
fi

echo "Verification complete. Record results in docs/reports/phase_10_11_runbook.md."
