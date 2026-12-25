# Phase 04 — Android / Kotlin Python Bridge

## 1. Role and Mission
Act as Senior Android/Kotlin Architect. Implement `PythonBridge.kt` inside `com.digitalkavach.app` hosting the verified embedded Python runtime (`digital_kavach_python/`) behind a Flutter `MethodChannel`.

## 2. Context and Source of Truth
- `android/app/src/main/kotlin/com/digitalkavach/app/MainActivity.kt`
- `android/app/src/main/kotlin/com/digitalkavach/app/SentinelBridge.kt` (follow existing channel style)
- `docs/architecture/android_python_runtime_decision.md`
- `docs/architecture/python_flutter_contract.md`

## 3. Previous Phase Reports to Read
- Phase 01 feasibility evidence (`GO` required).
- Phase 03 frozen contract report.

## 4. Prerequisites
- **HARD GATE:** Phase 01 must be `GO`.

## 5. Scope Fence
Android Gradle config + Kotlin bridge only. Do not modify Flutter UI screens yet.

## 6. Exact Files to Create
- `android/app/src/main/kotlin/com/digitalkavach/app/PythonBridge.kt`

## 7. Exact Files to Modify
- `android/settings.gradle.kts` (add verified Chaquopy plugin version).
- `android/app/build.gradle.kts` (configure Python source/deps, ABI filters, `filesDir` args).
- `android/app/src/main/kotlin/com/digitalkavach/app/MainActivity.kt` (register `PythonBridge`).

## 8. Files That Must Not Be Touched
- `lib/features/**`, `lib/data/rules/**`, `functions/**`, `KavachSentinelService.kt` (keep existing Sentinel working; wire later if desired), `android/app/src/main/AndroidManifest.xml` (no new permissions).

## 9. Detailed Technical Requirements
- Channel name: `com.digitalkavach.app/python_engine`.
- Methods: `initialize`, `health`, `scan`, `shutdown`.
- Execute all Python calls on a dedicated single-thread `ExecutorService` (never on Android main thread).
- Marshal `MethodChannel.Result` callbacks back onto `Handler(Looper.getMainLooper())`.
- Guard against concurrent `shutdown()` vs in-flight `scan()`.
- Reuse one singleton `MobileDetectionAdapter` instance inside Python.

## 10. Class and Function Contracts
```kotlin
class PythonBridge(context: Context, flutterEngine: FlutterEngine) {
    fun dispose()
}
```
Input to `scan`: `String requestJson` (Contract v1.0.0). Output: `String responseJson`.

## 11. Data and API Contracts
Strictly pass through Contract v1.0.0 JSON strings untouched (no field renaming or score math in Kotlin).

## 12. Database Changes
Set `DK_DB_PATH` env var pointing into `context.filesDir/kavach_py/db/digital_kavach.db` before initializing Python.

## 13. Security Requirements
- Never accept raw Python code strings from Flutter.
- Catch all `PyException` / `Throwable` and return JSON `BridgeResponse(status="runtime_unavailable"|"error")`.
- Never log raw `requestJson` message text in Logcat.

## 14. Error Handling
- Missing Python runtime → `status="runtime_unavailable"`.
- Invalid arguments → `status="error"`, `code="invalid_request"`.

## 15. Edge Cases
- Process death / activity recreation (`onDestroy` must not leave dangling executor threads).
- Rapid duplicate requests; UTF-8 Devanagari strings across JNI.

## 16. Unit Tests
JVM unit tests for JSON error envelope helper.

## 17. Integration Tests
Instrumented Android test invoking `initialize`, `health`, `scan` (message/URL/QR), `shutdown` offline.

## 18. Regression Tests
Verify existing `kavach/sentinel` and `com.digitalkavach.app/edge_llm` channels still respond correctly.

## 19. Performance Requirements
Zero main-thread blocking; record cold init and warm scan times.

## 20. Exact Verification Commands
```powershell
flutter build apk --debug --target-platform android-arm64
```

## 21. Expected Results
APK builds cleanly; instrumented test returns real `BridgeResponse` JSON offline.

## 22. Output Format
Modified Gradle diff, bridge channel spec, device test output, APK size delta.

## 23. Phase Report Contract
Follow Section 13 of `docs/master_project_blueprint.md`.

## 24. Rollback Procedure
Revert Gradle + `MainActivity.kt` changes and delete `PythonBridge.kt`.

## 25. Next Phase Prerequisites
Working `PythonBridge.kt` returning offline `ok` and `health` JSON on Android.

## 26. Non-Negotiable Restrictions
- Do not modify verdict/score/confidence in Kotlin.
- Do not add unnecessary Android permissions.
- Do not execute Python on the UI thread.
