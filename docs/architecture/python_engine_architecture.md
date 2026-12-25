# Python Detection Engine Architecture

Source audited: `vedantnagul-blip/digital-kavach` commit `82f3d4673957d614ed19fcfc1a589beb5dfccc6a`.

## Pipeline Overview

```mermaid
flowchart LR
    In["Input (value, input_type, sender)"] --> Val["Validate & Bound\nmsg<=50k, url<=8192, qr<=50k"]
    Val --> Route{input_type}
    Route -->|message| MD["MessageDetector.analyse()"]
    Route -->|url| UD["URLDetector.analyse()"]
    Route -->|domain| DD["DomainDetector.analyse()"]
    Route -->|qr + upi://| UPI["analyse_upi_uri()"]
    Route -->|auto| Auto["upi:// -> qr | http(s)/www/bare -> url | else -> message"]
    MD --> SP["ScamPatternEngine\n(indicator_library + patterns)"]
    MD --> IR["ImportedRuleEngine\n(594 rules, 20-pt cap)"]
    MD --> Emb["Embedded URL extraction\n-> URLDetector"]
    MD --> ML1["Optional message_model.joblib"]
    UD --> DD
    UD --> BI["BrandImpersonation\n(brand_domains.json)"]
    UD --> TI["ThreatIndex.lookup()\n(SQLite + verified_domains)"]
    UD --> ML2["Optional url_model.joblib"]
    DD --> ML3["Optional brand_model.joblib"]
    SP --> Comb["RiskEngine._combine()"]
    IR --> Comb
    Emb --> Comb
    BI --> Comb
    TI --> Comb
    ML1 --> Comb
    ML2 --> Comb
    ML3 --> Comb
    Comb --> Out["RiskResult.as_dict()"]
```

## Exact Public API (`detection/risk_engine.py`)

```python
class RiskEngine:
    def __init__(self, index: ThreatIndex | None = None, *, log_predictions: bool = True)
    def scan(self, value: str, input_type: str = "auto", sender: str | None = None) -> RiskResult
    def scan_message(self, text: str, sender: str | None = None) -> RiskResult
    def scan_url(self, url: str) -> RiskResult
    def scan_domain(self, domain: str) -> RiskResult
    def scan_qr_payload(self, payload: str) -> RiskResult
```

## Exact `RiskResult` Schema (`detection/__init__.py`)

| Field | Type | Semantics |
| :--- | :--- | :--- |
| `risk_score` | `float` (`0.0..100.0`) | Bounded heuristic/combined score; **not** a calibrated probability |
| `verdict` | `str` | `SAFE` (`<=29.9`), `SUSPICIOUS` (`>29.9` and `<70.0`), `SCAM` (`>=70.0`), or `UNVERIFIED` |
| `matched_indicators` | `list[dict]` | Non-zero-weight `Signal` dicts (`id`, `group`, `severity`, `description`, `source`, `confidence`, `weight`) |
| `explanation` | `str` | Plain-language summary referencing matched evidence groups + disclaimer |
| `evidence_sources` | `list[str]` | Unique source labels across signals |
| `confidence` | `float` (`0.2..0.95`) | Evidence corroboration index (capped at `0.6` for `SAFE`/`UNVERIFIED`) |
| `recommended_action` | `str` | Action string mapped from verdict (`ACTIONS[verdict]`) |
| `dimensions` | `dict[str, float]` | `message_content_risk`, `domain_reputation_risk`, `sender_authenticity_risk` (`0.0`), `verified_threat_intelligence` |
| `sender_authenticity` | `str` | Reported separately; never added to `risk_score` |
| `input_type` | `str` | `message`, `url`, `domain`, or `qr` |
| `model_version` | `str` | Loaded model version or `"none"` |
| `timestamp` | `str` | ISO-8601 UTC timestamp |

## Scoring Rules & Guards Preserved Verbatim

- Dimensions combine as `0.55 * domain + 0.45 * message` when both active, else `0.90 * active`, floored by `verified_threat_intelligence`.
- Fake government domain raises score floor to `80.0`.
- Unverified/unknown URL or domain without positive allowlist is upgraded from `SAFE` to `UNVERIFIED`.
- Public API exception boundary returns `_error_result()` with `verdict = "UNVERIFIED"` and signal `ERROR_HANDLED`.
- `ImportedRuleEngine` loads 594 rules (`572 regex`, `15 keyword_proximity`, `4 url_domain_rule`, `2 upi_rule`, `1 structure_rule`) with a **20-point total cap**.
- `features/text_features.py` includes clause-scoped `NEGATION_MARKERS` (EN/HI/MR) so warnings like `"do not share your OTP"` are not flagged as credential requests.
