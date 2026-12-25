# Phase 09 — Parity Corpus & Desktop Baseline Results

> **Strict Honesty Disclosure:** All results below were measured on **Desktop Python 3.11.2 (stdlib only, rules-only mode)** in the sandbox. **Android / Chaquopy on-device parity is `PENDING LOCAL ANDROID EXECUTION`** because `flutter`, `dart`, `java`, `javac`, `gradle`, and `adb` are unavailable in this sandbox.
>
> **Source Snapshot Disclosure:** The archive `digital-kavach-main (4).zip` referenced in the Master Prompt was not present in the workspace; `digital_kavach_python/` was extracted from `vedantnagul-blip/digital-kavach` at commit `82f3d4673957d614ed19fcfc1a589beb5dfccc6a`.

## Test Execution Summary (Desktop Baseline)

- **Command:** `python3 -m unittest discover -s digital_kavach_python/tests -v`
- **Result:** **11 passed, 0 failed, 0 skipped** (`1.263s`)
- **Corpus:** `digital_kavach_python/tests/parity_corpus.json` — **62 cases**
  - Categories: English/Hindi/Marathi/Hinglish messages, negation guards, phishing URLs, domains, brand lookalikes, fake `.gov` domains, UPI QR payloads, malformed/scheme-unsafe URLs.
- **Golden Baseline:** `digital_kavach_python/tests/parity_golden_desktop.json`

## Verdict & Status Distribution (62 Cases, Desktop Python 3.11.2)

| Metric | Value |
|---|---|
| `status == "ok"` | `62 / 62` |
| `SCAM` | `9` |
| `SUSPICIOUS` | `18` |
| `SAFE` | `31` |
| `UNVERIFIED` | `4` |

## Latency Benchmark (Desktop Python 3.11.2 — NOT Android)

| Metric | Desktop Value | Android Device Target | Android Status |
|---|---|---|---|
| Cold init | `48.22 ms` | `< 3,000 ms` | `PENDING LOCAL ANDROID EXECUTION` |
| Warm scan median | `6.22 ms` | `< 100 ms` | `PENDING LOCAL ANDROID EXECUTION` |
| Warm scan p95 | `8.32 ms` | `< 250 ms` | `PENDING LOCAL ANDROID EXECUTION` |
| Warm scan max | `109.47 ms` | `< 500 ms` | `PENDING LOCAL ANDROID EXECUTION` |

## Verified Guard & Fail-Safe Behavior

- **Negation guards verified:**
  - `msg_en_guard_otp_21` → `SAFE (0.0)`
  - `msg_hi_guard_otp_32` → `SAFE (0.0)`
  - `msg_mr_guard_otp_36` → `SAFE (0.0)`
- **Fail-safe `UNVERIFIED` verified (never mapped to `SAFE`):**
  - `url_unknown_41` → `UNVERIFIED (17.1)`
  - `url_javascript_50` → `UNVERIFIED (0.0)`
- **Negative security tests verified (`test_security_negative_cases`):**
  - Path-traversal model names rejected cleanly.
  - Tampered KB JSON returns explicit `runtime_unavailable`.
  - `javascript:` / `file://` URIs never return `SAFE`.
  - Null-byte + 50,000-character stress message handled without crash.
  - Injected engine exception returns explicit `error` envelope (never `SAFE`).

## Known Upstream Detection Limitations (Logged Honestly — Engine Unmodified)

Per project rules, the Python detection engine's scoring/verdicts were **not** silently altered. Two real upstream limitations surfaced in the 62-case baseline and should be addressed upstream (with real labeled eval data) before claiming detection-accuracy certification:

1. **`qr_upi_collect_note_59`** (`upi://pay?pa=refunddesk@ybl&pn=SBIRefund&am=15000&cu=INR&tn=Enter%20PIN%20to%20receive%20refund`) → returned **`SAFE (0.0)`**.
2. **`msg_mixed_clause_negation_62`** (mixed negation + active phishing clause) → returned **`SAFE (11.4)`**.

## How to Run Android Parity Locally

1. Apply `docs/architecture/phase_01_chaquopy_gradle_patch.md`.
2. Build and install debug APK on a real Android device or emulator (`arm64-v8a` / `x86_64`).
3. Replay `digital_kavach_python/tests/parity_corpus.json` through `PythonDetectionService.scan()` (via an integration test or debug console hook).
4. Compare each case's `verdict`, `risk_score` (tolerance `±0.01`), `status`, and record cold-init / warm p50 / p95 / max latency and RSS/APK delta.
5. Do **not** remove `lib/data/rules/rule_engine.dart` until Android parity matches `parity_golden_desktop.json` on all 62 cases.
