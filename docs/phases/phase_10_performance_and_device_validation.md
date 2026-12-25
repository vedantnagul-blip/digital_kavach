# Phase 10 — Performance & Real-Device Validation

## 1. Role and Mission
Act as Performance & Android Systems Engineer. Measure real startup, scan latency, RAM, battery impact, and APK/AAB size on physical Android hardware across target ABIs.

## 2. Context and Source of Truth
- `docs/architecture/android_python_runtime_decision.md`
- `android/app/build.gradle.kts`

## 3. Previous Phase Reports to Read
- Phase 09 parity results report.

## 4. Prerequisites
- Passing Phase 09 parity and regression suites.

## 5. Scope Fence
Benchmarking, profiling, and targeted non-behavioural optimizations (e.g., ABI splits, caching compiled regexes/KB in singleton adapter).

## 6. Exact Files to Create
- `docs/reports/phase_10_device_benchmarks.md`

## 7. Exact Files to Modify
- Only measured bottleneck fixes (must re-pass Phase 09 parity after any optimization).

## 8. Files That Must Not Be Touched
- Detection thresholds, rules, weights, Contract `v1.0.0`.

## 9. Detailed Technical Requirements
Measure on at least one physical Android device (`arm64-v8a`, and `armeabi-v7a` if supported):
- App cold start (with and without lazy Python init).
- First `initialize()` duration (KB copy + `RiskEngine` load).
- Warm `scan()` latency: median, p95, max across message, URL, QR, and 50k-char stress input.
- Peak RAM (`dumpsys meminfo com.digitalkavach.app`).
- APK size (universal vs per-ABI split) and AAB download size estimate.
- Repeated 50-scan stress test (no memory leak or thermal crash).
- Airplane Mode confirmation.

## 10. Class and Function Contracts
No contract changes.

## 11. Data and API Contracts
No contract changes.

## 12. Database Changes
None.

## 13. Security Requirements
Benchmark in release/profile mode (no debug cleartext flags).

## 14. Error Handling
Verify zero ANRs under rapid consecutive scans.

## 15. Edge Cases
- Low-RAM device (3–4 GB RAM) with optional MediaPipe Gemma weights absent vs present.
- OEM aggressive background killing (note in Health Center OEM guide).

## 16. Unit Tests
Re-run Python & Flutter tests if any optimization changes code.

## 17. Integration Tests
50-scan stress run + process death recovery check.

## 18. Regression Tests
Re-verify Phase 09 parity if any Python module was edited.

## 19. Performance Requirements
Establish concrete measured baselines (record actual numbers; never invent targets as if achieved).

## 20. Exact Verification Commands
```powershell
flutter build apk --release --analyze-size --target-platform android-arm64
adb shell dumpsys meminfo com.digitalkavach.app
```

## 21. Expected Results
Complete benchmark table with device model, Android version, ABI, timings, RAM, and APK/AAB size.

## 22. Output Format
Markdown report with raw measurements + bottleneck recommendations.

## 23. Phase Report Contract
Follow Section 13 of `docs/master_project_blueprint.md`.

## 24. Rollback Procedure
Revert any optimization that breaks parity or stability.

## 25. Next Phase Prerequisites
Stable memory profile, zero ANRs, acceptable measured APK size.

## 26. Non-Negotiable Restrictions
- Do not fabricate device benchmarks or run only on desktop and claim mobile performance.
