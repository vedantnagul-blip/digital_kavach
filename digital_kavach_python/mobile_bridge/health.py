"""Read-only runtime, knowledge-base, model, and SQLite health inspection.

Never deserializes `.joblib` artifacts and never prints raw user messages/URLs.
"""
from __future__ import annotations

import hashlib
import importlib.util
import json
import sqlite3
import sys
from pathlib import Path
from typing import Any

from config.settings import KB, MODELS, SETTINGS
from datasets.preprocessing import TLDEXTRACT_AVAILABLE
from models.prediction import load_metadata
from mobile_bridge.schemas import SCHEMA_VERSION, SUPPORTED_SCAN_TYPES

REQUIRED_KB_FILES: tuple[str, ...] = (
    "brand_domains.json",
    "verified_domains.json",
    "indian_scam_patterns.json",
    "scam_taxonomy.json",
    "imported_rules_v5_original.json",
)

EXPECTED_MODELS: tuple[str, ...] = (
    "message_model",
    "url_model",
    "brand_model",
)

REQUIRED_DB_TABLES: tuple[str, ...] = (
    "threat_indicators",
    "verified_domains",
    "phishing_urls",
    "malware_urls",
    "brand_domains",
    "scam_patterns",
    "prediction_logs",
)


def _sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def inspect_knowledge_base(kb_dir: Path | None = None) -> dict[str, Any]:
    target = kb_dir or KB
    files: dict[str, Any] = {}
    all_ok = True
    for name in REQUIRED_KB_FILES:
        path = target / name
        if not path.is_file():
            all_ok = False
            files[name] = {"present": False, "valid_json": False, "size_bytes": 0, "sha256": None}
            continue
        try:
            data = json.loads(path.read_text(encoding="utf-8"))
            valid_json = isinstance(data, (dict, list))
        except (OSError, json.JSONDecodeError, UnicodeDecodeError):
            valid_json = False
        if not valid_json:
            all_ok = False
        files[name] = {
            "present": True,
            "valid_json": valid_json,
            "size_bytes": path.stat().st_size,
            "sha256": _sha256_file(path),
        }
    return {"ok": all_ok, "directory": str(target), "files": files}


def inspect_models(models_dir: Path | None = None) -> dict[str, Any]:
    target = models_dir or MODELS
    statuses: dict[str, Any] = {}
    any_binary = False
    for name in EXPECTED_MODELS:
        binary = target / f"{name}.joblib"
        meta_path = target / f"{name}.metadata.json"
        cal_path = target / f"{name}.calibration.json"
        has_binary = binary.is_file()
        any_binary = any_binary or has_binary
        meta = load_metadata(name) if (models_dir is None and meta_path.is_file()) else {}
        if models_dir is not None and meta_path.is_file():
            try:
                meta = json.loads(meta_path.read_text(encoding="utf-8"))
            except (OSError, json.JSONDecodeError):
                meta = {}
        statuses[name] = {
            "binary_present": has_binary,
            "binary_sha256": _sha256_file(binary) if has_binary else None,
            "metadata_present": meta_path.is_file(),
            "calibration_present": cal_path.is_file(),
            "version": meta.get("version"),
            "warning": meta.get("warning"),
        }
    return {
        "directory": str(target),
        "ml_inference_enabled": any_binary,
        "rules_only_mode": not any_binary,
        "models": statuses,
    }


def inspect_sqlite_db(db_path: Path | None = None) -> dict[str, Any]:
    target = db_path or (
        SETTINGS.db_path if SETTINGS.db_path.is_absolute() else SETTINGS.resolved_db_path()
    )
    if not target.is_file():
        return {
            "present": False,
            "path": str(target),
            "integrity": "missing",
            "populated": False,
            "tables": {},
        }
    con: sqlite3.Connection | None = None
    try:
        con = sqlite3.connect(f"file:{target}?mode=ro", uri=True, timeout=5)
        integrity_row = con.execute("PRAGMA integrity_check").fetchone()
        integrity = integrity_row[0] if integrity_row else "unknown"
        existing = {
            row[0]
            for row in con.execute(
                "SELECT name FROM sqlite_master WHERE type='table'"
            ).fetchall()
        }
        table_counts: dict[str, int] = {}
        for tbl in REQUIRED_DB_TABLES:
            if tbl in existing:
                row = con.execute(f'SELECT COUNT(*) FROM "{tbl}"').fetchone()
                table_counts[tbl] = int(row[0]) if row else 0
        populated = table_counts.get("threat_indicators", 0) > 0
        return {
            "present": True,
            "path": str(target),
            "size_bytes": target.stat().st_size,
            "integrity": integrity,
            "populated": populated,
            "tables": table_counts,
        }
    except sqlite3.Error as exc:
        return {
            "present": True,
            "path": str(target),
            "integrity": f"error:{type(exc).__name__}",
            "populated": False,
            "tables": {},
        }
    finally:
        if con is not None:
            con.close()


def _has_module(name: str) -> bool:
    return importlib.util.find_spec(name) is not None


def collect_health_report(
    *,
    engine_initialized: bool,
    kb_dir: Path | None = None,
    models_dir: Path | None = None,
    db_path: Path | None = None,
) -> dict[str, Any]:
    kb = inspect_knowledge_base(kb_dir)
    models = inspect_models(models_dir)
    db = inspect_sqlite_db(db_path)
    return {
        "schema_version": SCHEMA_VERSION,
        "runtime": {
            "python_version": sys.version.split()[0],
            "engine_initialized": engine_initialized,
            "supported_scan_types": sorted(SUPPORTED_SCAN_TYPES),
            "offline_capable": True,
            "android_runtime_verified": False,
            "optional_packages": {
                "tldextract": TLDEXTRACT_AVAILABLE,
                "sqlalchemy": _has_module("sqlalchemy"),
                "joblib": _has_module("joblib"),
                "numpy": _has_module("numpy"),
                "sklearn": _has_module("sklearn"),
            },
        },
        "knowledge_base": kb,
        "models": models,
        "database": db,
        "status": "ready" if kb["ok"] else "degraded",
    }
