# Phase Dependency Graph

A failed prerequisite **blocks** all downstream phases.

```mermaid
flowchart TD
    P00["Phase 00: Project Discovery & Source Audit"] --> P01["Phase 01: Architecture & Android Runtime Feasibility Gate"]
    P00 --> P02["Phase 02: Portable Python Runtime Package (desktop DONE)"]
    P02 --> P03["Phase 03: Python Mobile Adapter & Frozen Contract v1.0.0"]
    P01 --> P04["Phase 04: Android/Kotlin Python Bridge"]
    P03 --> P04
    P01 --> P05["Phase 05: Resources, Private Storage, SQLite & Models"]
    P02 --> P05
    P03 --> P06["Phase 06: Flutter Detection Service (Contract Client)"]
    P04 --> P06
    P05 --> P06
    P06 --> P07["Phase 07: Flutter Screen Integration"]
    P04 --> P08["Phase 08: Offline Security & Privacy Hardening"]
    P05 --> P08
    P07 --> P08
    P07 --> P09["Phase 09: Integration Testing & Desktop-Android Parity"]
    P08 --> P09
    P09 --> P10["Phase 10: Performance & Real-Device Validation"]
    P10 --> P11["Phase 11: Android Release Packaging"]
    P11 --> P12["Phase 12: Final Acceptance & Release Readiness"]
```

## Critical Gates

1. **Phase 01 Hard Stop:** If Chaquopy (or an approved offline alternative) cannot import `RiskEngine` and execute offline scans on AGP `8.7.3` / Kotlin `2.1.0` / `minSdk 26`, **stop** Phases 04–12 and issue an Architecture Decision Record.
2. **Phase 03 Contract Freeze:** No changes to `mobile_bridge/schemas.py` after Phase 03 without major version bump and impact analysis.
3. **Phase 09 Parity Gate:** Do **not** remove existing Dart `RuleEngine` scoring (`lib/data/rules/rule_engine.dart`) until desktop-vs-Android functional parity passes.
4. **Phase 12 Honesty Gate:** Functional parity is **not** production scam-detection certification. Open independent human-validation gaps remain explicitly documented.
