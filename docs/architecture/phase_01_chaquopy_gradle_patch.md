# Phase 01 — Opt-In Chaquopy Gradle Patch

> **Status:** Prepared as an opt-in patch doc. `android/settings.gradle.kts` and `android/app/build.gradle.kts` were intentionally **not** modified automatically because Gradle/Android SDK are unavailable in the sandbox (`java`, `javac`, `gradle`, `adb`, `flutter`, `dart` missing). Apply and verify locally on your Windows/macOS/Linux machine with Android Studio / Gradle `8.12`.

## Verified Repository Baseline

- Gradle: `8.12`
- AGP: `8.7.3`
- Kotlin: `2.1.0`
- JVM target: `17`
- `compileSdk`: `36`
- `minSdk`: `26`
- `ndkVersion`: `27.0.12077973`
- Existing native engine: MediaPipe `tasks-genai:0.10.14` (`android/app/build.gradle.kts`)
- Reflection-safe bridge already installed: `android/app/src/main/kotlin/com/digitalkavach/app/PythonBridge.kt`
- Asset installer already installed: `android/app/src/main/kotlin/com/digitalkavach/app/PythonResourceInstaller.kt`
- Backup exclusions already wired: `android/app/src/main/res/xml/{backup_rules,data_extraction_rules}.xml`

## Step 1 — Register Chaquopy Plugin (`android/settings.gradle.kts`)

Add inside `pluginManagement { plugins { ... } }`:

```kotlin
id("com.chaquo.python") version "16.0.0" apply false
```

(Check the latest Chaquopy 16.x release notes for AGP `8.7.3` / Python `3.11` wheel compatibility before locking the version.)

## Step 2 — Configure Chaquopy in `android/app/build.gradle.kts`

1. Add plugin inside `plugins { ... }`:

```kotlin
id("com.chaquo.python")
```

2. Ensure ABIs match the wheels you ship (inside `android { defaultConfig { ... } }`):

```kotlin
ndk {
    abiFilters += listOf("arm64-v8a", "x86_64")
}
```

3. Configure the `chaquopy` block inside `android { ... }`:

```kotlin
chaquopy {
    defaultConfig {
        version = "3.11"
        buildPython("python3.11") // Adjust to local Python 3.11 path on Windows (e.g. "C:/Python311/python.exe")
        pip {
            // Core rules-only mode requires zero third-party packages!
            // Uncomment only after verifying Android wheel availability:
            // install("-r", "../../digital_kavach_python/requirements-android.txt")
        }
    }
    sourceSets {
        getByName("main") {
            srcDir("../../digital_kavach_python")
        }
    }
}
```

> **Note:** Exclude `tests/` and large dev files from APK packaging using `sourceSets` or Chaquopy `pyc` / exclude rules if desired, or point `srcDir` at a staging folder containing only the 24 runtime files + `mobile_bridge/` (the 5 KB JSONs are already installed by `PythonResourceInstaller` from `android/app/src/main/assets/kavach_py/`).

## Step 3 — Verify Reflection Binding (`PythonBridge.kt`)

No changes are required in `PythonBridge.kt`, `PythonResourceInstaller.kt`, or `MainActivity.kt`. Once Chaquopy is linked:
- `Python.isStarted()` is detected automatically via reflection (`com.chaquo.python.Python`).
- `AndroidPlatform(context)` starts the embedded interpreter on a single dedicated worker thread.
- `PythonResourceInstaller.ensureInstalled()` verifies SHA-256 of the 5 KB JSONs against `PACKAGE_MANIFEST.json` and sets `DK_DATA_DIR`, `DK_KB_DIR`, and `DK_MODELS_DIR` before importing `mobile_bridge.adapter`.
- `health()` flips `engine_initialized: true` and `status: "ready"` (while honestly keeping `android_runtime_verified: false` until you run device parity tests and record results).

## Step 4 — Local Verification Commands

```powershell
# 1. Build debug APK and confirm Chaquopy packages Python 3.11 cleanly
flutter build apk --debug

# 2. Run Flutter unit tests (incl. MethodChannel client contract tests)
flutter test test/python_detection_service_test.dart

# 3. Inspect APK size & ABI footprint
flutter build apk --analyze-size --target-platform android-arm64
```
