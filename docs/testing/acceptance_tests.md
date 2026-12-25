# End-to-End Acceptance Criteria

All items must have attached evidence before Phase 12 sign-off.

- [ ] **Phase 01 evidence:** Chaquopy (or approved offline alternative) builds on AGP `8.7.3` / Kotlin `2.1.0` / `minSdk 26` and runs offline on Android.
- [ ] **Single authoritative engine:** Flutter displays Python `verdict`, `risk_score`, and `confidence` unmodified.
- [ ] **Zero duplicate scoring:** Duplicate Dart `RuleEngine` scoring retired (or strictly gated behind parity sign-off).
- [ ] **Offline-first verified:** Message, URL, domain, auto, and QR payload scans succeed in Airplane Mode.
- [ ] **Fail-safe verified:** `error`, `incomplete`, `runtime_unavailable`, and timeout states never render `SAFE`.
- [ ] **Resource integrity:** All 5 KB JSONs pass SHA-256 verification on Android.
- [ ] **Model truthfulness:** Missing `.joblib` binaries clearly show `rules_only_mode: true`.
- [ ] **Privacy verified:** Zero raw user message text logged or sent to external servers by default.
- [ ] **Existing features preserved:** Onboarding (10 langs), Elder Mode, TTS, OCR, camera QR, Share intake, Sentinel Mode, Recovery Copilot, Family Shield all pass smoke tests.
- [ ] **Parity passed:** Desktop ↔ Android parity corpus passes 100% (excluding `timestamp`/`duration_ms`).
- [ ] **Performance measured:** Cold init, warm scan latency, RAM, and APK/AAB size recorded on physical hardware.
- [ ] **Honest release note:** Independent human-reviewed multilingual accuracy gaps remain explicitly disclosed.
