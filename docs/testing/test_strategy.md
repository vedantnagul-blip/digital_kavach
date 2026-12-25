# Test Strategy

Separate every verification layer — never conflate unit/parity success with independent real-world scam-detection accuracy.

| Layer | Document | Tooling | Current Status |
| :--- | :--- | :--- | :--- |
| 1. Python portable package tests | [`python_package_tests.md`](python_package_tests.md) | stdlib `unittest` | **9/9 passing** (Python 3.11.2, rules-only) |
| 2. Flutter unit & widget tests | [`flutter_tests.md`](flutter_tests.md) | `flutter test` | Pending local SDK repair (`packages/flutter_test`) |
| 3. Android bridge integration tests | [`android_integration_tests.md`](android_integration_tests.md) | Instrumented Android test / emulator | Pending Phase 01 & 04 |
| 4. Desktop ↔ Android parity tests | [`parity_tests.md`](parity_tests.md) | Shared JSON fixture corpus | Pending Phase 09 |
| 5. Acceptance & release gates | [`acceptance_tests.md`](acceptance_tests.md) | Manual + automated checklist | Pending Phase 12 |
| 6. Independent detection accuracy | Upstream `data/validation/` | Human-reviewed EN/HI/MR/Hinglish corpus | **Not yet supplied** (out of integration scope) |

## Hard Rules
- No fabricated pass counts.
- No synthetic examples presented as independent real-world evidence.
- Every bug fix requires a regression test at the lowest layer that reproduces it.
