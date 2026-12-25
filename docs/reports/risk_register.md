# Risk Register

| ID | Risk | Likelihood | Impact | Mitigation | Owner / Phase |
| :--- | :--- | :--- | :--- | :--- | :--- |
| R1 | Chaquopy incompatible with AGP `8.7.3` / Kotlin `2.1.0` / `compileSdk 36` / `minSdk 26` | Medium | High | Mandatory Phase 01 feasibility gate before Phases 04–12 | Phase 01 |
| R2 | Missing `.joblib` binaries mistaken for active ML inference | High | Medium | `health()` reports `ml_inference_enabled: false` and `rules_only_mode: true` explicitly | Phase 02 / 07 |
| R3 | Synthetic Indian-language training data overstates accuracy | High | High | Keep explicit warnings visible; require independent human-reviewed corpus before production claims | Phase 12 |
| R4 | Duplicate scoring engines drift (`FastRuleEngine.kt`, Dart `RuleEngine`, Python `RiskEngine`) | High | High | Freeze Contract v1.0.0; run parity tests in Phase 09; retire duplicate Dart scoring | Phase 03 / 09 |
| R5 | Operational error / timeout displayed as `SAFE` | Low (now guarded) | Critical | `BridgeResponse.status` + fail-safe `VerdictLevelX.fromWire('UNVERIFIED') -> amber` | Phase 03 / 06 / 08 |
| R6 | `config/settings.py` `mkdir()` crashes on read-only APK paths | Medium | Medium | Redirect writable dirs (`DK_DB_PATH`) into Android `context.filesDir` | Phase 05 |
| R7 | Pickle deserialization RCE via untrusted `.joblib` | Low | Critical | Path-traversal guard + SHA-256 verification + never accept user-supplied model files | Phase 05 / 08 |
| R8 | APK size bloat from Python runtime + native wheels | Medium | Medium | Exclude `sklearn`/`lightgbm`/`pandas`; ship rules-only stdlib + `tldextract`; measure per ABI | Phase 01 / 10 |
| R9 | ReDoS from complex regex in imported 594 rules | Low | Medium | Keep 50k input cap; benchmark worst-case inputs in Phase 10; plan timeout/linear engine | Phase 08 / 10 |
| R10 | Discontinued `flutter_gemma: 0.2.0` breaks future Flutter upgrades | Medium | Low | Decouple Gemma as optional helper; never block Python integration | Future roadmap |
| R11 | Corrupted local Flutter SDK `flutter_test` breaks CI/dev tests | High (observed on user PC) | Low | Restore SDK via `git checkout -- packages/flutter_test` | Dev setup |
| R12 | Python explanations are English-only | Medium | Medium | Keep native 10-language verdict headers/actions in Flutter while displaying Python evidence | Phase 07 |
