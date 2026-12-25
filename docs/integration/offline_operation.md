# Offline Operation Guarantee

- **Knowledge base:** All 5 JSON files live locally inside `digital_kavach_python/knowledge_base/` (~888 KB).
- **URL & domain scanning:** Performs zero HTTP fetches, zero redirect following, and zero DNS lookups.
- **Public suffix list:** `tldextract` is instantiated with `suffix_list_urls=()` (bundled offline snapshot). If absent, a documented stdlib multi-part suffix fallback handles common Indian and global suffixes (`.co.in`, `.gov.in`, `.nic.in`, etc.).
- **SQLite threat index:** `ThreatIndex.load()` treats the SQLite DB as optional; missing or empty DB still runs all rules, heuristics, brand checks, and KB lookups.
- **ML models:** Missing `.joblib` binaries automatically run in `rules_only_mode: true` with zero crashes.
- **Flutter interim fallback:** `AiRouter.hybridAnalyze()` degrades gracefully when the interim HTTP FastAPI server is unreachable.
