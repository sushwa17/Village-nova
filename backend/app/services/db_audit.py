"""
VillageNova Week 22 Database Index & Row-Level Security (RLS) Auditor (Team D).

Scans all chronological SQL migrations under `supabase/migrations/` to verify:
1. Every created table has `ENABLE ROW LEVEL SECURITY`.
2. Every table has at least one `CREATE POLICY` statement.
3. Every table has at least one covering index (`CREATE [UNIQUE] INDEX`).
Returns an actionable audit report consumed by `GET /v1/admin/db-index-audit`
and rendered inside the Next.js Supervisor Web Admin Portal.
"""

from datetime import datetime, timezone
import os
import re
from typing import Any, Dict, List


_CREATE_TABLE_RE = re.compile(
    r"CREATE\s+TABLE\s+(?:IF\s+NOT\s+EXISTS\s+)?(?:public\.)?([a-zA-Z0-9_]+)",
    re.IGNORECASE,
)
_ENABLE_RLS_RE = re.compile(
    r"ALTER\s+TABLE\s+(?:public\.)?([a-zA-Z0-9_]+)\s+ENABLE\s+ROW\s+LEVEL\s+SECURITY",
    re.IGNORECASE,
)
_CREATE_POLICY_RE = re.compile(
    r"CREATE\s+POLICY\s+['\"][^'\"]+['\"]\s+ON\s+(?:public\.)?([a-zA-Z0-9_]+)",
    re.IGNORECASE,
)
_CREATE_INDEX_RE = re.compile(
    r"CREATE\s+(?:UNIQUE\s+)?INDEX\s+(?:IF\s+NOT\s+EXISTS\s+)?([a-zA-Z0-9_]+)\s+ON\s+(?:public\.)?([a-zA-Z0-9_]+)",
    re.IGNORECASE,
)


def _migrations_dir() -> str:
    return os.path.abspath(
        os.path.join(os.path.dirname(__file__), "..", "..", "..", "supabase", "migrations")
    )


def run_migration_index_and_rls_audit() -> Dict[str, Any]:
    mig_dir = _migrations_dir()
    files: List[str] = []
    if os.path.isdir(mig_dir):
        files = sorted(f for f in os.listdir(mig_dir) if f.endswith(".sql"))

    tables: Dict[str, Dict[str, Any]] = {}
    all_indexes: List[Dict[str, str]] = []

    for fname in files:
        fpath = os.path.join(mig_dir, fname)
        with open(fpath, "r", encoding="utf-8") as fh:
            sql = fh.read()

        for match in _CREATE_TABLE_RE.finditer(sql):
            tname = match.group(1).lower()
            tables.setdefault(
                tname,
                {
                    "table_name": tname,
                    "defined_in": fname,
                    "rls_enabled": False,
                    "policy_count": 0,
                    "indexes": [],
                },
            )

        for match in _ENABLE_RLS_RE.finditer(sql):
            tname = match.group(1).lower()
            if tname in tables:
                tables[tname]["rls_enabled"] = True

        for match in _CREATE_POLICY_RE.finditer(sql):
            tname = match.group(1).lower()
            if tname in tables:
                tables[tname]["policy_count"] += 1

        for match in _CREATE_INDEX_RE.finditer(sql):
            idx_name = match.group(1)
            tname = match.group(2).lower()
            all_indexes.append({"index_name": idx_name, "table_name": tname, "migration": fname})
            if tname in tables and idx_name not in tables[tname]["indexes"]:
                tables[tname]["indexes"].append(idx_name)

    table_reports: List[Dict[str, Any]] = []
    rls_covered = 0
    policy_covered = 0
    indexed_covered = 0

    for tname in sorted(tables.keys()):
        info = tables[tname]
        has_rls = bool(info["rls_enabled"])
        has_policy = int(info["policy_count"]) > 0
        idx_count = len(info["indexes"])
        if has_rls:
            rls_covered += 1
        if has_policy:
            policy_covered += 1
        if idx_count > 0:
            indexed_covered += 1

        issues: List[str] = []
        if not has_rls:
            issues.append("Missing ENABLE ROW LEVEL SECURITY")
        if not has_policy:
            issues.append("Missing RLS CREATE POLICY")
        if idx_count == 0:
            issues.append("No secondary/composite index defined")

        table_reports.append(
            {
                "table_name": tname,
                "defined_in": info["defined_in"],
                "rls_enabled": has_rls,
                "policy_count": info["policy_count"],
                "index_count": idx_count,
                "indexes": info["indexes"],
                "status": "pass" if not issues else "warning",
                "issues": issues,
            }
        )

    total_tables = len(table_reports)
    rls_pct = round((rls_covered / total_tables) * 100.0, 2) if total_tables else 100.0
    policy_pct = round((policy_covered / total_tables) * 100.0, 2) if total_tables else 100.0
    idx_pct = round((indexed_covered / total_tables) * 100.0, 2) if total_tables else 100.0
    all_passing = all(t["status"] == "pass" for t in table_reports)

    return {
        "audited_at": datetime.now(timezone.utc).isoformat(),
        "migrations_scanned": len(files),
        "migration_files": files,
        "total_tables": total_tables,
        "total_indexes": len(all_indexes),
        "rls_coverage_pct": rls_pct,
        "policy_coverage_pct": policy_pct,
        "index_coverage_pct": idx_pct,
        "overall_status": "pass" if all_passing else "needs_attention",
        "tables": table_reports,
    }
