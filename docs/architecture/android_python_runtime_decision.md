# Android Python Runtime Decision

> **Status: GATE OPEN — ANDROID COMPATIBILITY UNVERIFIED**
> Do **not** begin Phase 04 (`PythonBridge.kt`) until Phase 01 produces build and device evidence.

## Verified Flutter Android Baseline (from repository)

| Setting | Actual Value | Source File |
| :--- | :--- | :--- |
| Application ID / Namespace | `com.digitalkavach.app` | `android/app/build.gradle.kts` |
| Android Gradle Plugin (AGP) | `8.7.3` | `android/settings.gradle.kts` |
| Gradle Wrapper | `8.12` | `android/gradle/wrapper/gradle-wrapper.properties` |
| Kotlin Android Plugin | `2.1.0` | `android/settings.gradle.kts` |
| `compileSdk` | `36` | `android/app/build.gradle.kts` |
| `minSdk` | `26` (MediaPipe GenAI requirement) | `android/app/build.gradle.kts` |
| `ndkVersion` | `27.0.12077973` | `android/app/build.gradle.kts` |
| Java / Kotlin Target | `17` | `android/app/build.gradle.kts`, `android/build.gradle.kts` |
| `multiDexEnabled` | `true` | `android/app/build.gradle.kts` |

## Runtime Strategy Comparison

| Criterion | Option A: Chaquopy (Embedded Python) | Option B: FastAPI HTTP (`python_api/`) | Option C: Pure-Dart Port | Option D: Briefcase / CPython embed |
| :--- | :--- | :--- | :--- | :--- |
| 100% offline on Android | **Yes** | No (requires running server/LAN/Cloud) | Yes | Yes |
| Preserves authoritative Python code | **Yes (100%)** | **Yes (100%)** | No (rewrite risk & drift) | Yes |
| Rules-only deps (`stdlib` + `tldextract`) | **High feasibility** (must verify) | Verified working | N/A | High complexity |
| Heavy ML deps (`sklearn`, `lightgbm`, `pandas`) | **Unlikely / high APK bloat** | Verified working | Requires ONNX/TFLite conversion | Very high complexity |
| AGP 8.7.3 / Kotlin 2.1.0 / `minSdk 26` | **UNVERIFIED — test in Phase 01** | Already works | N/A | Unverified |
| APK size impact (rules-only) | Moderate (~15–35 MB per ABI, **estimate — must measure**) | Minimal | Minimal | Large |
| Maintenance complexity | Low–Medium (single engine) | Low (needs hosting) | High (two engines) | Very high |
| iOS support | Android-only | Cross-platform | Cross-platform | Complex |

## Recommended Decision Path

1. **Primary target to prove in Phase 01:** **Chaquopy with `digital_kavach_python/` in rules-only mode** (`tldextract` + Python stdlib; **no** `scikit-learn`, `lightgbm`, `pandas`, `requests`, `streamlit`, `SQLAlchemy` required at scan time).
2. **Interim active bridge (already on branch):** `python_api/api.py` + `PythonBackendProvider` remains usable for desktop/emulator development and server-side ML testing until Phase 01 completes.
3. **If Chaquopy fails Phase 01** (e.g., AGP 8.7.3 or ABI incompatibility):
   - Evaluate pinning/upgrading Chaquopy release supporting AGP 8.7+, OR
   - Evaluate embedded CPython (e.g., `serious_python` / `chaquopy` isolated library module), OR
   - Export rules + threat index into a signed read-only JSON/SQLite artifact consumed by a thin native engine *only* after formal ADR approval. **Do not silently switch to a mandatory cloud API.**

## Phase 01 Feasibility Gate Checklist (Must All Pass)

- [ ] Chaquopy Gradle plugin resolves and syncs cleanly with AGP `8.7.3`, Gradle `8.12`, Kotlin `2.1.0`.
- [ ] Proof APK builds for `arm64-v8a` (and records APK size delta).
- [ ] Proof imports `mobile_bridge.MobileDetectionAdapter` and `detection.risk_engine.RiskEngine`.
- [ ] Proof executes real `message`, `url`, and `qr` scans in Airplane Mode (offline).
- [ ] Proof returns exact `BridgeResponse` JSON to a minimal Flutter test screen.
- [ ] Build logs, device OS version, cold-start time, and scan latency recorded.
