# Desktop ↔ Android Parity Tests (Phase 09)

Purpose: prove the Android-embedded Python runtime produces **identical outputs** to desktop Python for the same inputs (excluding `timestamp` and `duration_ms`).

## Parity Corpus (minimum 60 cases)
- English scam messages (KYC, OTP, digital arrest, lottery, job scam, electricity bill, fake challan).
- Hindi & Marathi scam messages (Devanagari).
- Hinglish / mixed-script messages.
- Benign banking OTP warnings containing negation markers (`"do not share your OTP"`).
- URLs: known brand lookalikes, fake government domains, bare domains, IP hosts, punycode, unknown `.example` URLs (must be `UNVERIFIED`, never `SAFE`).
- UPI QR URIs: normal merchant payment, suspicious collect/note, mismatched brand/payee.
- Edge cases: empty, whitespace, emoji, oversized (`>8192` URL, `>50000` msg), malformed JSON.

## Pass Criteria
- 100% match on `status`, `result.verdict`, `result.risk_score`, `result.confidence`, `result.dimensions`, and set of `matched_indicators[].id`.
- 0 exceptions turning into `SAFE`.
- 0 differences between `tldextract` results on desktop vs Android (if `tldextract` is bundled; otherwise document exact multi-part suffix differences).
