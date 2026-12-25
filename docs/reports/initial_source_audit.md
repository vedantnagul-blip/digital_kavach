# Initial Source Audit Report (Phase 00)

## Audited Source Identities

| Project | Identity | Branch / Commit | Access Notes |
| :--- | :--- | :--- | :--- |
| **Flutter Android app** | `vedantnagul-blip/digital_kavach` (`/home/user/digital_kavach`) | `arena/f7f60436-digital-kavach` @ `2c59f47` (branched from `main` @ `8f76a90`) | Full source access |
| **Python detection engine** | `vedantnagul-blip/digital-kavach` (cloned read-only to `/tmp/digital-kavach-src`) | `main` @ `82f3d4673957d614ed19fcfc1a589beb5dfccc6a` | `digital-kavach-main (4).zip` was not attached in workspace; audited GitHub `main` directly |

## Python Findings

- **Runtime closure (AST-verified):** `config/`, `detection/`, `database/`, `features/`, `models/prediction.py`, `datasets/preprocessing.py`, plus `datasets/downloaders.py` (only for 1-line `utcnow()`).
- **Heavy deps leaked into runtime closure by top-level imports:** `requests` (via `downloaders.py`), `sklearn` (via `features/text_features.py`), `joblib` & `numpy` (via `models/prediction.py`), `sqlalchemy` (via `database/`).
- **Decoupled in `digital_kavach_python/`:** Pure rules/URL/domain/UPI scanning passes **9/9 tests on Python 3.11.2 stdlib alone**.
- **Model binaries:** **Zero `.joblib` files** committed in the Git repository. Only `brand_model.metadata.json`, `message_model.metadata.json`, and `url_model.metadata.json` exist.
- **Database:** **No populated `.db` file** committed in Git; `ThreatIndex.load()` falls back gracefully to `knowledge_base/*.json` (`~888 KB`).
- **Release status:** Development/validation build only — majority of Indian-language examples are synthetic (`message_model` synthetic holdout: 14 rows, F1 `0.80`, FPR `0.20`).
- **QR capability:** Parses `upi://pay?...` strings and URL/text payloads; **no** camera/image QR decoding.

## Flutter Findings

- **Architecture:** Riverpod (`2.6.1`), GoRouter (`14.8.1`), Hive (`prefs`, `cache`, `feed`, `queue`, `ai_state`, `recovery`), Firebase (`core`, `auth`, `firestore`, `functions`, `crashlytics`), 10 Indian languages (`en`, `hi`, `mr`, `ta`, `te`, `bn`, `gu`, `kn`, `ml`, `pa`), Elder Mode, TTS.
- **Android config:** `com.digitalkavach.app`, AGP `8.7.3`, Gradle `8.12`, Kotlin `2.1.0`, `compileSdk = 36`, `minSdk = 26`, `ndkVersion = 27.0.12077973`, JVM `17`, `multiDexEnabled = true`.
- **Kotlin layer (11 files):** `MainActivity.kt` (hosts `SentinelBridge` + MediaPipe Gemma `com.digitalkavach.app/edge_llm`), `KavachSentinelService.kt`, `FastRuleEngine.kt` (12 mirrored rules), `SentinelBridge.kt`, `SentinelPrefs.kt`, `SentinelQueue.kt`, `DedupStore.kt`, `BootReceiver.kt`, `WarnActionReceiver.kt`, `WarnNotifier.kt`, `Bridge.kt` (stub TODO).
- **Duplicate scoring engines found:**
  1. Dart `RuleEngine` (`lib/data/rules/rule_engine.dart`, 594 rules `v5.0.0-maximum-500-defense` in `assets/rules.json`)
  2. Kotlin `FastRuleEngine.kt` (12 mirrored rules for Sentinel notification listener)
  3. Python `RiskEngine` (`imported_rule_engine.py` has the **same 594 rules**!)
- **Other observations:**
  - `flutter_gemma: 0.2.0` is marked discontinued upstream (`pubspec get`).
  - `lib/core/utils/api_keys.dart` was 0 bytes on `main`; restored as secret-free `--dart-define` stub at commit `2c59f47`.
  - `lib/data/ai/ai_router.dart` has commented-out cloud AI blocks leaving 5 pre-existing unused imports + 1 unused helper (`_saveVerdictLocal`).
  - `lib/features/scanner/scanner_service.dart` has 1 pre-existing unused import (`kavach_exception.dart`).
  - User's Windows Flutter SDK `3.22.2` had local corruption inside `packages/flutter_test/` (unrelated pharmacy/GST tests); noted for repair before running `flutter test`.
  - Interim HTTP FastAPI bridge (`python_api/api.py` + `PythonBackendProvider`) is already implemented on this branch and verified end-to-end on Windows against `msg-2026-12-24-group42`.
