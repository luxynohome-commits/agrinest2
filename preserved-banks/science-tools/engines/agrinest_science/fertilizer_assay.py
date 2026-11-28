"""Commercial fertilizer label/CoA normalization with explicit chemical basis.

The user supplies a traceable product assay. This module never fabricates
commercial concentrations or claims independent manufacturer verification.
"""
from __future__ import annotations
from math import isfinite
from .units import normalize_analyte

_ALLOWED={"NO3_N","NH4_N","P","K","Ca","Mg","S","Fe","Mn","Zn","Cu","B","Mo","Na","Cl"}

def normalize_product_assay(assay:dict)->dict:
    if not isinstance(assay,dict):raise ValueError("Commercial assay must be an object")
    source=assay.get("coa_reference")
    if not isinstance(source,str) or len(source.strip())<6:
        raise ValueError("A traceable certificate/label reference is required")
    if not isinstance(assay.get("manufacturer"),str) or not assay["manufacturer"].strip():
        raise ValueError("Manufacturer identity is required")
    rows=assay.get("declared_percentages")
    if not isinstance(rows,list) or not rows:raise ValueError("Declared nutrient percentages required")
    out={};labels={}
    for row in rows:
        species=row["species"]
        try:pct=float(row["percent_w_w"])
        except (ValueError,TypeError):raise ValueError("Invalid percent w/w")
        if not isfinite(pct) or not 0<=pct<=100:raise ValueError("Percent must be in 0..100")
        x=normalize_analyte(species,pct,"mg/L")
        if x.nutrient not in _ALLOWED:
            raise ValueError(f"Not a supported fertilizer nutrient label: {species}")
        if x.nutrient in out:
            raise ValueError(f"Duplicate nutrient basis {x.nutrient}; no overlapping oxide/element forms")
        out[x.nutrient]=x.elemental_mg_l/100
        labels[x.nutrient]=species
    if sum(out.values())>1.000001:
        raise ValueError("Declared elemental nutrient mass fractions exceed 100%")
    return {"composition":out,"label_basis":labels,"manufacturer":assay["manufacturer"],
            "coa_reference":source,"lot_id":assay.get("lot_id"),
            "user_confirmed":assay.get("assay_verified_by_user") is True,
            "status":"user_supplied_coa_not_independently_verified",
            "field_use_approved":False}
