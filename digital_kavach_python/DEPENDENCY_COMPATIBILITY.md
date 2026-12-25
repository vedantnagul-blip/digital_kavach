# Dependency Compatibility Classification

Source audited: `vedantnagul-blip/digital-kavach` commit `82f3d4673957d614ed19fcfc1a589beb5dfccc6a` (`requirements.txt`).

Android compatibility status: **UNVERIFIED** (no Chaquopy/Gradle/device proof has been executed in this sandbox).

| Original Package | Version Spec | Used in Runtime Closure? | Classification | Android Runtime Notes |
| :--- | :--- | :--- | :--- | :--- |
| `tldextract` | `>=5.1` | Yes (`datasets/preprocessing.py`) | **Required for Android inference** (recommended; stdlib fallback provided) | Pure Python; uses bundled offline PSL snapshot (`suffix_list_urls=()`). Must still be smoke-tested in Chaquopy. |
| `SQLAlchemy` | `>=2.0` | Optional (`database/connection.py`, `models.py`, `repository.py`) | **Required for desktop inference / Optional on Android** | `ThreatIndex.load()` and `mobile_bridge.health` already use stdlib `sqlite3`. ORM `Repository` is only needed for writes/prediction logs. |
| `numpy` | `>=1.24` | Optional (`models/prediction.py`, `detection/url_detector.py`) | **Optional** (ML models only) | Native C extensions; Chaquopy offers prebuilt wheels for select Python/ABI versions only. Not needed in rules-only mode. |
| `joblib` | `>=1.3` | Optional (`models/prediction.py`) | **Optional** (ML models only) | Pure Python, but `.joblib` binaries are absent from the source repo and must pass hash verification before loading. |
| `scikit-learn` | `>=1.3` | Optional (`features/text_features.py` training; unpickling `.joblib` models) | **Training only / Unsupported or high-risk on Android** | Heavy native C/Cython/SciPy dependency stack; lazy-imported in this package so rules-only mode requires zero `sklearn`. |
| `lightgbm` | `>=4.0` | No | **Training only / Unsupported on Android** | Native C++ OpenMP binary; desktop/server only. |
| `imbalanced-learn` | `>=0.11` | No | **Training only** | Never needed at scan time. |
| `pandas` | `>=2.0` | No | **Training / data collection only** | Heavy native binary; excluded. |
| `requests` | `>=2.31` | Decoupled (`utcnow()` inlined in `detection/__init__.py`) | **Data collection only** | Offline scanning performs zero network requests; excluded. |
| `beautifulsoup4` | `>=4.12` | No | **Data collection only** | Excluded. |
| `dnspython` | `>=2.4` | No | **Data collection / research only** | Scanning performs zero DNS lookups; excluded. |
| `python-whois` | `>=0.8` | No | **Data collection / research only** | Excluded. |
| `pydantic` | `>=2.0` | No (only in optional FastAPI HTTP bridge) | **Desktop / API only** | `mobile_bridge/schemas.py` uses stdlib `dataclasses`. |
| `matplotlib` | `>=3.7` | No | **Reporting / development only** | Excluded. |
| `seaborn` | `>=0.12` | No | **Reporting / development only** | Excluded. |
| `pytest` | `>=7.4` | No | **Development / test only** | Package tests use stdlib `unittest` so they run everywhere. |
| `streamlit` | `>=1.35,<2.0` | No | **Desktop UI only** | Excluded. |
