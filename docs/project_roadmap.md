# Digital Kavach — Phase-Wise Engineering Roadmap

All phases are sequential and gated by verifiable prerequisites. See [`architecture/phase_dependency_graph.md`](architecture/phase_dependency_graph.md).

| Phase | Document | Primary Objective | Gate / Exit Evidence |
| :--- | :--- | :--- | :--- |
| **00** | [`phases/phase_00_project_discovery.md`](phases/phase_00_project_discovery.md) | Complete source audit of both repos & feature preservation matrix | Completed in [`reports/initial_source_audit.md`](reports/initial_source_audit.md) |
| **01** | [`phases/phase_01_architecture_and_runtime_feasibility.md`](phases/phase_01_architecture_and_runtime_feasibility.md) | Prove Chaquopy (or offline alternative) on actual AGP 8.7.3 / Kotlin 2.1.0 / minSdk 26 | Minimal APK imports `RiskEngine` & returns real JSON offline |
| **02** | [`phases/phase_02_python_runtime_package.md`](phases/phase_02_python_runtime_package.md) | Finalize & verify `digital_kavach_python/` runtime closure & manifest | **Desktop complete** (9/9 pass); Android packaging pending Phase 01 |
| **03** | [`phases/phase_03_python_mobile_adapter_and_contract.md`](phases/phase_03_python_mobile_adapter_and_contract.md) | Freeze Contract v1.0.0 & `mobile_bridge/` JSON adapter | Contract frozen; negative/error tests pass |
| **04** | [`phases/phase_04_android_python_bridge.md`](phases/phase_04_android_python_bridge.md) | Implement Kotlin `PythonBridge.kt` MethodChannel with background thread execution | Flutter calls Kotlin → Python offline without ANR |
| **05** | [`phases/phase_05_resources_database_and_models.md`](phases/phase_05_resources_database_and_models.md) | Bundle KB JSONs into Android private storage, handle SQLite init & optional signed `.joblib` | SHA-256 verification passes on first launch & upgrade |
| **06** | [`phases/phase_06_flutter_detection_service.md`](phases/phase_06_flutter_detection_service.md) | Build Dart `PythonDetectionService` preserving Python verdict/score/confidence verbatim | Unit tests with mocked MethodChannel pass |
| **07** | [`phases/phase_07_flutter_screen_integration.md`](phases/phase_07_flutter_screen_integration.md) | Wire `ScannerScreen`, `ScanResultScreen`, `HealthCenterScreen`, `SettingsScreen` | All UI states (`ok`, `incomplete`, `runtime_unavailable`, `error`) rendered |
| **08** | [`phases/phase_08_offline_security_and_privacy.md`](phases/phase_08_offline_security_and_privacy.md) | Enforce no raw logging, no cleartext release HTTP, input limits, model hash checks | Security checklist & static checks pass |
| **09** | [`phases/phase_09_integration_testing_and_parity.md`](phases/phase_09_integration_testing_and_parity.md) | Execute desktop-vs-Android parity suite & Flutter regression suite | 100% verdict/score parity; retire duplicate Dart scoring only after sign-off |
| **10** | [`phases/phase_10_performance_and_device_validation.md`](phases/phase_10_performance_and_device_validation.md) | Measure cold start, scan latency, RAM, APK/AAB size on physical Android devices | Benchmarks recorded across target ABIs (`arm64-v8a`, `armeabi-v7a`) |
| **11** | [`phases/phase_11_android_release_packaging.md`](phases/phase_11_android_release_packaging.md) | Configure R8/ProGuard, signing, Play/APK packaging, cleartext off in release | Signed release AAB/APK installs & scans offline |
| **12** | [`phases/phase_12_final_acceptance_and_release_readiness.md`](phases/phase_12_final_acceptance_and_release_readiness.md) | Final acceptance review preserving honest validation limitations | Written release decision with open human-validation caveats |
