"""Manual climate snapshot. No device, network, nutrition or actuator integration."""
from datetime import datetime
from pydantic import BaseModel, ConfigDict, Field, model_validator
from .climate_monitor import climate_reading

class ManualClimateReading(BaseModel):
    model_config = ConfigDict(extra="forbid", strict=True, allow_inf_nan=False)
    timestamp: str = Field(min_length=1, max_length=50)
    zone_id: str = Field(min_length=1, max_length=80)
    air_temp_c: float = Field(ge=-40, le=70)
    rh_percent: float = Field(ge=0, le=100)
    leaf_temp_c: float | None = Field(default=None, ge=-40, le=70)
    ppfd_umol_m2_s: float | None = Field(default=None, ge=0, le=10000)
    illuminance_lux: float | None = Field(default=None, ge=0, le=300000)
    co2_ppm: float | None = Field(default=None, ge=0, le=10000)
    outside_temp_c: float | None = Field(default=None, ge=-60, le=70)
    outside_rh_percent: float | None = Field(default=None, ge=0, le=100)
    outside_radiation_w_m2: float | None = Field(default=None, ge=0, le=2000)
    wind_m_s: float | None = Field(default=None, ge=0, le=150)
    rootzone_temp_c: float | None = Field(default=None, ge=-40, le=70)
    rootzone_vwc_percent: float | None = Field(default=None, ge=0, le=100)
    heating_on: bool | None = None
    ventilation_on: bool | None = None
    cooling_on: bool | None = None
    shading_on: bool | None = None
    supplemental_light_on: bool | None = None

    @model_validator(mode="after")
    def check(self):
        if not self.zone_id.strip():
            raise ValueError("Zone required")
        t = datetime.fromisoformat(self.timestamp.replace("Z", "+00:00"))
        if t.utcoffset() is None:
            raise ValueError("Timestamp must include UTC offset")
        return self

def analyze_manual(r: ManualClimateReading) -> dict:
    data = r.model_dump()
    missing = [key for key, value in data.items() if value is None]
    physics = climate_reading(r.air_temp_c, r.rh_percent, r.leaf_temp_c)
    return {
        "source": "manual_entry", "reading": data, "physics": physics,
        "missing_optional_fields": missing,
        "inside_minus_outside_temp_c": (r.air_temp_c-r.outside_temp_c if r.outside_temp_c is not None else None),
        "dli_mol_m2_day": None, "forecast": None,
        "limitations": ["DLI requires time-integrated PPFD; lux is not converted without spectral evidence",
                         "Forecast requires adequate timestamped history; this snapshot alone is insufficient",
                         "Outside measurements and equipment states are recorded, not a calibrated simulation"],
        "stored": False, "field_use_approved": False, "automatic_actuator_commands": [],
    }
