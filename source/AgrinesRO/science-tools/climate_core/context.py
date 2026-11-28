"""Agronomic pathway selection and strict substrate/crop context validation."""
import json
from pathlib import Path
CATALOG=Path(__file__).resolve().parent/"data"/"crop_catalog.json"

def crop_catalog():return json.loads(CATALOG.read_text(encoding="utf-8"))

def validate_context(*,crop:str,growth_stage:str,system:str,substrate:str)->dict:
    data=crop_catalog()
    if crop not in data['crops']:raise ValueError(f"Unsupported crop id {crop}")
    if growth_stage not in data['crops'][crop]['stages']:
        raise ValueError(f"Growth stage {growth_stage!r} invalid for {crop}")
    if system not in data['systems']:raise ValueError(f"Unsupported system id {system}")
    if substrate not in data['systems'][system]:
        raise ValueError(f"Substrate {substrate!r} not validated for system {system}")
    requires={"water":["individual nutrient species", "pH measured", "EC measured"],
              "soil":["extraction method", "sample depth", "soil response calibration"],
              "drain":["measured ion concentrations", "volume", "time interval"]}
    return {"crop":crop,"growth_stage":growth_stage,"system":system,"substrate":substrate,
            "required_evidence":requires,"automatic_crop_targets_validated":False,
            "status":"context_accepted_targets_require_scientific_reference"}
