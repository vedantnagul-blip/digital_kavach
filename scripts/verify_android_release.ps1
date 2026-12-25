# Digital Kavach — Local Android Verification & Release Script (Windows PowerShell)
# Covers Phases 01, 02, 04, 06, 07, 08, 09, 10, 11 checks cleanly.
# Usage:  powershell -ExecutionPolicy Bypass -File scripts/verify_android_release.ps1 [-BuildRelease]

param(
    [switch]$BuildRelease
)

$ErrorActionPreference = "Stop"

Write-Host "`n=== [1/6] Python Unit Tests & Parity Baseline ===" -ForegroundColor Cyan
python -m unittest discover -s digital_kavach_python/tests -v

Write-Host "`n=== [2/6] Verify PACKAGE_MANIFEST.json SHA-256 ===" -ForegroundColor Cyan
python -c "import hashlib, json; from pathlib import Path; p=Path('digital_kavach_python'); a=Path('android/app/src/main/assets/kavach_py'); m=json.loads((a/'PACKAGE_MANIFEST.json').read_text()); bad=[k for k,v in m['file_sha256'].items() if hashlib.sha256((p/k).read_bytes()).hexdigest()!=v]; kb_bad=[k for k,v in m['file_sha256'].items() if k.startswith('knowledge_base/') and hashlib.sha256((a/k).read_bytes()).hexdigest()!=v]; print('pkg_mismatches:', len(bad), 'asset_kb_mismatches:', len(kb_bad)); assert not bad and not kb_bad"

Write-Host "`n=== [3/6] Flutter Static Analysis ===" -ForegroundColor Cyan
flutter analyze

Write-Host "`n=== [4/6] Flutter Unit & Contract Parity Tests ===" -ForegroundColor Cyan
flutter test test/python_detection_service_test.dart test/python_parity_golden_test.dart

Write-Host "`n=== [5/6] Debug APK Build (Verifies Kotlin + Chaquopy Gradle Sync) ===" -ForegroundColor Cyan
flutter build apk --debug

if ($BuildRelease) {
    Write-Host "`n=== [6/6] Release AAB + ARM64 Size Analysis ===" -ForegroundColor Cyan
    flutter build appbundle --release
    flutter build apk --analyze-size --target-platform android-arm64
} else {
    Write-Host "`n=== [6/6] Skipped Release AAB (pass -BuildRelease to build) ===" -ForegroundColor Yellow
}

Write-Host "`nVerification complete. Record results in docs/reports/phase_10_11_runbook.md." -ForegroundColor Green
