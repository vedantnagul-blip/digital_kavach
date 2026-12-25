"""Normalisation helpers. Deterministic and offline (no DNS, no page fetches)."""
from __future__ import annotations
import ipaddress
import re
import unicodedata
from urllib.parse import urlsplit, urlunsplit

try:
    import tldextract
except ImportError:  # pragma: no cover - optional pure-stdlib fallback
    tldextract = None  # type: ignore[assignment]

PREPROCESSING_VERSION = "1.0.0"

# Bundled public-suffix snapshot: no network lookups, works offline.
_EXTRACT = tldextract.TLDExtract(suffix_list_urls=()) if tldextract is not None else None
TLDEXTRACT_AVAILABLE = _EXTRACT is not None
_MULTI_PART_SUFFIXES = frozenset({
    "co.in", "gov.in", "nic.in", "ac.in", "edu.in", "org.in", "net.in", "res.in",
    "gen.in", "firm.in", "ind.in", "mil.in", "co.uk", "org.uk", "gov.uk", "ac.uk",
    "com.au", "net.au", "org.au", "gov.au", "co.nz", "co.jp", "com.br", "co.za",
})
_WS = re.compile(r"\s+")


def _fallback_extract(host: str) -> tuple[str, str, str]:
    """Minimal offline eTLD+1 fallback used ONLY when tldextract is absent."""
    cleaned = (host or "").lower().strip(".")
    if not cleaned or is_ip_host(cleaned):
        return cleaned, "", ""
    parts = cleaned.split(".")
    if len(parts) < 2:
        return cleaned, "", ""
    if len(parts) >= 3 and ".".join(parts[-2:]) in _MULTI_PART_SUFFIXES:
        return parts[-3], ".".join(parts[:-3]), ".".join(parts[-2:])
    return parts[-2], ".".join(parts[:-2]), parts[-1]


def normalize_message(text: str) -> str:
    """NFKC + whitespace collapse. Keep digits, currency and punctuation:
    they carry signal (amounts, OTPs, phone numbers)."""
    if text is None:
        return ""
    return _WS.sub(" ", unicodedata.normalize("NFKC", str(text))).strip()


def normalize_url(url: str) -> str:
    """Canonical, comparable URL string. Never resolves or visits the URL."""
    s = normalize_message(url)
    if not s:
        return ""
    if "://" not in s:
        s = "http://" + s            # scheme default for comparison only; NOT a safety signal
    try:
        p = urlsplit(s)
        host = (p.hostname or "").lower().rstrip(".")
        if host.startswith("xn--"):
            pass                     # keep punycode: it is itself a feature
        port = f":{p.port}" if p.port else ""
        netloc = host + port
        path = p.path or "/"
        return urlunsplit((p.scheme.lower(), netloc, path, p.query, ""))
    except ValueError:
        return s.lower()


def registered_domain(url_or_host: str) -> str:
    """eTLD+1 (pay-level domain) using the bundled public suffix list."""
    s = (url_or_host or "").strip()
    if not s:
        return ""
    if "://" in s:
        s = urlsplit(s).hostname or ""
    else:
        s = s.split("/")[0].split(":")[0]
    try:
        if _EXTRACT is not None:
            e = _EXTRACT(s)
            return f"{e.domain}.{e.suffix}".lower() if e.suffix else s.lower()
        dom, _sub, suffix = _fallback_extract(s)
        return f"{dom}.{suffix}".lower() if suffix else s.lower()
    except Exception:                                        # noqa: BLE001
        return s.lower()


def host_of(url: str) -> str:
    s = normalize_message(url)
    if "://" not in s:
        s = "http://" + s
    try:
        return (urlsplit(s).hostname or "").lower().rstrip(".")
    except ValueError:
        return ""


def is_ip_host(url_or_host: str) -> bool:
    h = host_of(url_or_host) if "://" in url_or_host else url_or_host.split("/")[0]
    try:
        ipaddress.ip_address(h.strip("[]"))
        return True
    except ValueError:
        return False


def domain_parts(url_or_host: str) -> tuple[str, str, str, str]:
    """(registered_domain, subdomain, suffix, hostname)."""
    h = host_of(url_or_host) if "://" in url_or_host else (url_or_host or "").lower().split("/")[0]
    if _EXTRACT is not None:
        e = _EXTRACT(h)
        reg = f"{e.domain}.{e.suffix}".lower() if e.suffix else h
        return reg, e.subdomain.lower(), e.suffix.lower(), h
    dom, sub, suffix = _fallback_extract(h)
    reg = f"{dom}.{suffix}".lower() if suffix else h
    return reg, sub.lower(), suffix.lower(), h


def dedup_key_url(url: str) -> str:
    return normalize_url(url)


def dedup_key_message(text: str) -> str:
    return normalize_message(text).lower()
