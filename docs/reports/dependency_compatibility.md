# Dependency Compatibility Report

Full package-by-package table is maintained alongside the portable package in [`digital_kavach_python/DEPENDENCY_COMPATIBILITY.md`](../../digital_kavach_python/DEPENDENCY_COMPATIBILITY.md).

## Key Highlights

- **16 packages** audited from upstream `vedantnagul-blip/digital-kavach/requirements.txt`.
- **0 native C/C++ packages strictly required** for rules-only offline inference in `digital_kavach_python/` (verified **9/9 pass** on Python 3.11.2 stdlib).
- **1 pure-Python package recommended** for Android runtime: `tldextract>=5.1,<6.0` (bundled offline PSL snapshot, `suffix_list_urls=()`).
- **Optional (desktop/ML/ORM only):** `SQLAlchemy>=2.0`, `numpy>=1.24`, `joblib>=1.3`, `scikit-learn>=1.3`.
- **Excluded (never ship on Android):** `lightgbm`, `pandas`, `imbalanced-learn`, `requests`, `beautifulsoup4`, `dnspython`, `python-whois`, `pydantic`, `matplotlib`, `seaborn`, `pytest`, `streamlit`.
- **Android compatibility status:** **UNVERIFIED** (requires Phase 01 Chaquopy/Gradle build proof).
- **Flutter dependency note:** `flutter_gemma: 0.2.0` is discontinued upstream (replaced by `flutter_edge_ai`); plan migration separately without blocking Python engine integration.
