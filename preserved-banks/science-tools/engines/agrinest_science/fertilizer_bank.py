"""Traceable fertilizer catalog: 22 theoretical salts + user-imported commercial CoAs.

Commercial product assays are never inferred from grade names, brands or country.
N-P2O5-K2O grade labels cannot determine nitrate/ammonium/urea speciation.
SQLite is local-only. This database is NOT bundled with real user data.
"""
from __future__ import annotations
import csv
from contextlib import nullcontext
import hashlib
import io
import json
from pathlib import Path
import re
import sqlite3
from datetime import datetime, timezone
from typing import Any

from .catalog import catalog
from .fertilizer_assay import normalize_product_assay

_PRODUCT_ID = re.compile(r"^CUSTOM_[A-Za-z0-9][A-Za-z0-9_-]{0,95}$")
_LABEL = re.compile(r"^\s*(\d{1,2}(?:\.\d+)?)\s*[-–/]\s*(\d{1,2}(?:\.\d+)?)\s*[-–/]\s*(\d{1,2}(?:\.\d+)?)\s*$")
_ANALYTE_COLUMNS = ("NO3-N", "NH4-N", "P", "P2O5", "K", "K2O", "Ca", "Mg", "S", "SO4-S",
                    "Fe", "Mn", "Zn", "Cu", "B", "Mo", "Na", "Cl")


def parse_npk_grade(label: str) -> dict:
    """Read a *label*, not a chemically resolved fertilizer composition."""
    if not isinstance(label, str):
        raise ValueError("NPK grade label must be text")
    m = _LABEL.fullmatch(label)
    if not m:
        raise ValueError("Expected grade label N-P2O5-K2O, e.g. 20-20-20")
    n, p2o5, k2o = (float(x) for x in m.groups())
    if n + p2o5 + k2o > 100 or any(x > 100 for x in (n,p2o5,k2o)):
        raise ValueError("Invalid fertilizer label percentages")
    return {"N_total_percent": n, "P2O5_percent": p2o5, "K2O_percent": k2o,
            "nitrogen_species": "unknown", "usable_for_optimizer": False,
            "warning": "Total N grade does not identify NO3-N, NH4-N, urea-N; no inferred nutrient speciation"}


class FertilizerBank:
    def __init__(self, path: str | Path):
        self.path = Path(path)
        self.path.parent.mkdir(parents=True, exist_ok=True)
        with self._db() as db:
            db.executescript("""
                CREATE TABLE IF NOT EXISTS products (
                    product_id TEXT PRIMARY KEY,
                    product_name TEXT NOT NULL,
                    manufacturer TEXT NOT NULL,
                    form TEXT NOT NULL,
                    grade_label TEXT,
                    lot_id TEXT,
                    coa_reference TEXT NOT NULL,
                    coa_sha256 TEXT,
                    assay_json TEXT NOT NULL,
                    verified_by_user INTEGER NOT NULL CHECK (verified_by_user IN (0,1)),
                    updated_at TEXT NOT NULL
                );
                CREATE INDEX IF NOT EXISTS ix_fert_manufacturer ON products(manufacturer);
                CREATE TABLE IF NOT EXISTS revisions (
                    revision_id INTEGER PRIMARY KEY AUTOINCREMENT,
                    product_id TEXT NOT NULL,
                    previous_sha256 TEXT,
                    new_sha256 TEXT NOT NULL,
                    changed_at TEXT NOT NULL,
                    reason TEXT NOT NULL
                );
            """)

    def _db(self):
        return sqlite3.connect(self.path)

    def add_commercial(self, *, product_id: str, product_name: str,
                       manufacturer: str, coa_reference: str,
                       declared_percentages: list[dict], form: str = "unspecified",
                       grade_label: str | None = None, lot_id: str | None = None,
                       assay_verified_by_user: bool = False,
                       coa_sha256: str | None = None, reason: str = "New manufacturer assay",
                       _db_connection: sqlite3.Connection | None = None) -> dict:
        if not isinstance(product_id, str) or not _PRODUCT_ID.fullmatch(product_id):
            raise ValueError("Commercial product id must begin CUSTOM_ and be stable")
        for label, value in (("product_name",product_name),("manufacturer",manufacturer),
                             ("coa_reference",coa_reference),("reason",reason)):
            if not isinstance(value,str) or not value.strip() or len(value)>500:
                raise ValueError(f"Valid {label} required")
        if not isinstance(form,str) or not form.strip() or len(form)>60:
            raise ValueError("Invalid product form")
        if grade_label is not None:
            parse_npk_grade(grade_label)
        if coa_sha256 is not None and not re.fullmatch(r"[a-fA-F0-9]{64}",coa_sha256):
            raise ValueError("Invalid certificate SHA256")
        if not isinstance(assay_verified_by_user,bool):
            raise ValueError("assay_verified_by_user must be boolean")
        assay = {"manufacturer": manufacturer, "coa_reference": coa_reference,
                 "lot_id": lot_id, "assay_verified_by_user": assay_verified_by_user,
                 "declared_percentages": declared_percentages}
        normalized = normalize_product_assay(assay)
        encoded = json.dumps(assay, ensure_ascii=False, sort_keys=True, separators=(",", ":"))
        digest = hashlib.sha256(encoded.encode("utf-8")).hexdigest()
        now = datetime.now(timezone.utc).isoformat()
        with (nullcontext(_db_connection) if _db_connection is not None else self._db()) as db:
            existing = db.execute("SELECT assay_json FROM products WHERE product_id=?",(product_id,)).fetchone()
            previous = hashlib.sha256(existing[0].encode()).hexdigest() if existing else None
            if previous and previous != digest and reason == "New manufacturer assay":
                raise ValueError("Assay changed: explicit revision reason required")
            db.execute("""INSERT INTO products
                (product_id,product_name,manufacturer,form,grade_label,lot_id,coa_reference,
                 coa_sha256,assay_json,verified_by_user,updated_at)
                VALUES (?,?,?,?,?,?,?,?,?,?,?)
                ON CONFLICT(product_id) DO UPDATE SET product_name=excluded.product_name,
                manufacturer=excluded.manufacturer,form=excluded.form,grade_label=excluded.grade_label,
                lot_id=excluded.lot_id,coa_reference=excluded.coa_reference,
                coa_sha256=excluded.coa_sha256,assay_json=excluded.assay_json,
                verified_by_user=excluded.verified_by_user,updated_at=excluded.updated_at""",
                (product_id,product_name,manufacturer,form,grade_label,lot_id,coa_reference,
                 coa_sha256,encoded,int(assay_verified_by_user),now))
            if previous != digest:
                db.execute("INSERT INTO revisions(product_id,previous_sha256,new_sha256,changed_at,reason) VALUES (?,?,?,?,?)",
                           (product_id,previous,digest,now,reason))
        return {"product_id":product_id,"product_name":product_name,
                "status":"user_confirmed_assay_not_independently_verified" if assay_verified_by_user else "pending_assay_review",
                "composition":normalized["composition"],"assay_sha256":digest,
                "field_use_approved":False}

    def get(self, product_id: str) -> dict:
        with self._db() as db:
            row = db.execute("SELECT product_name,manufacturer,form,grade_label,lot_id,coa_reference,coa_sha256,assay_json,verified_by_user,updated_at FROM products WHERE product_id=?",(product_id,)).fetchone()
        if row is None:
            raise KeyError(product_id)
        keys=("product_name","manufacturer","form","grade_label","lot_id","coa_reference","coa_sha256","assay_json","verified_by_user","updated_at")
        result=dict(zip(keys,row))
        result["product_id"]=product_id
        result["assay"]=json.loads(result.pop("assay_json"))
        result["normalized"]=normalize_product_assay(result["assay"])
        result["verified_by_user"]=bool(result["verified_by_user"])
        result["field_use_approved"]=False
        return result

    def search(self, query: str = "", limit: int = 100) -> list[dict]:
        if not isinstance(query,str) or len(query)>150:
            raise ValueError("Invalid query")
        if not isinstance(limit,int) or isinstance(limit,bool) or not 1 <= limit <= 1000:
            raise ValueError("limit must be 1..1000")
        with self._db() as db:
            rows=db.execute("""SELECT product_id,product_name,manufacturer,grade_label,
                       verified_by_user FROM products WHERE product_name LIKE ? OR manufacturer LIKE ?
                       OR product_id LIKE ? ORDER BY manufacturer,product_name LIMIT ?""",
                       tuple("%"+query+"%" for _ in range(3))+(limit,)).fetchall()
        return [dict(zip(("product_id","product_name","manufacturer","grade_label","verified_by_user"),r)) for r in rows]

    def revisions(self, product_id: str) -> list[dict]:
        with self._db() as db:
            rows=db.execute("SELECT previous_sha256,new_sha256,changed_at,reason FROM revisions WHERE product_id=? ORDER BY revision_id",(product_id,)).fetchall()
        return [dict(zip(("previous_sha256","new_sha256","changed_at","reason"),r)) for r in rows]

    def import_csv(self, content: str, *, reason: str = "CSV assay import") -> dict:
        """Atomic import: validate every row before writing anything."""
        if not isinstance(content,str) or len(content)>4_000_000:
            raise ValueError("CSV content missing or exceeds 4 MB")
        reader=csv.DictReader(io.StringIO(content))
        required={"product_id","product_name","manufacturer","coa_reference"}
        if not reader.fieldnames or not required.issubset(reader.fieldnames):
            raise ValueError("CSV missing required columns")
        rows=list(reader)
        if len(rows)>2000:
            raise ValueError("CSV batch exceeds 2000 products")
        if not rows:
            return {"imported":0,"ids":[]}
        ids=[]
        # Parse first. Database transaction below ensures all-or-none for SQL writes.
        prepared=[]
        for row in rows:
            nutrients=[]
            for name in _ANALYTE_COLUMNS:
                if row.get(name) not in (None,""):
                    nutrients.append({"species":name,"percent_w_w":float(row[name])})
            if not nutrients:
                raise ValueError("Each row needs explicitly resolved nutrient assay species")
            pid=row["product_id"]
            if pid in ids:raise ValueError("Duplicate product id in import")
            ids.append(pid)
            prepared.append(dict(product_id=pid,product_name=row["product_name"],
                 manufacturer=row["manufacturer"],coa_reference=row["coa_reference"],
                 declared_percentages=nutrients,form=row.get("form") or "unspecified",
                 grade_label=row.get("grade_label") or None,lot_id=row.get("lot_id") or None,
                 assay_verified_by_user=(row.get("assay_verified_by_user","").lower() in ("true","yes","1")),
                 reason=reason))
        # validate all rows before first write, to avoid partially accepted imports
        for item in prepared:
            if not _PRODUCT_ID.fullmatch(item["product_id"]):raise ValueError("Invalid product id")
            normalize_product_assay({"manufacturer":item["manufacturer"],
                "coa_reference":item["coa_reference"],"declared_percentages":item["declared_percentages"]})
            if item["grade_label"] is not None:parse_npk_grade(item["grade_label"])
        # Save after validation. Per-row revision tracking is preserved.
        with self._db() as db:
            for item in prepared:
                self.add_commercial(**item, _db_connection=db)
        return {"imported":len(ids),"ids":ids}

    @staticmethod
    def theoretical_reference_catalog() -> dict:
        return catalog()
