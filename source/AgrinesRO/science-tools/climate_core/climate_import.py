"""Safe user-configured CSV adapter for time-stamped greenhouse sensor exports.

No vendor-specific or Bluetooth driver is claimed. Every unit maps explicitly.
"""
from __future__ import annotations
import csv
from io import StringIO
from math import isfinite
from typing import Any
from .climate_monitor import _reading, ALLOWED_NUMERICS, MAX_OBSERVATIONS

_DIGITS = str.maketrans("۰۱۲۳۴۵۶۷۸۹٠١٢٣٤٥٦٧٨٩٫−", "01234567890123456789.-")


def import_climate_csv(*, csv_text: str, columns: dict[str, str],
                       zone_id: str, sensor_id: str, max_rows: int = 5000) -> dict:
    """Map documented CSV headers to the exact JSON contract (Celsius, %, PPFD, ppm).

    Dates must already have a timezone offset. Numeric comma/solidus ambiguity is rejected.
    """
    if not isinstance(csv_text, str) or not csv_text.strip() or len(csv_text.encode('utf8')) > 1024 * 1024:
        raise ValueError("CSV text must contain 1..1,048,576 bytes")
    if not isinstance(columns, dict) or not columns or set(columns) - ({"timestamp"} | set(ALLOWED_NUMERICS)):
        raise ValueError("Columns map must use known climate metric names")
    if "timestamp" not in columns or not isinstance(columns["timestamp"], str):
        raise ValueError("timestamp column mapping is mandatory")
    if isinstance(max_rows, bool) or not isinstance(max_rows, int) or not 1 <= max_rows <= MAX_OBSERVATIONS:
        raise ValueError("Invalid max_rows")
    if any(not isinstance(v, str) or not v.strip() for v in columns.values()):
        raise ValueError("Column header names must be nonempty strings")
    reader = csv.DictReader(StringIO(csv_text))
    if not reader.fieldnames or len(reader.fieldnames) > 100:
        raise ValueError("CSV header missing or too wide")
    if not set(columns.values()).issubset(set(reader.fieldnames)):
        raise ValueError("Mapped column headers not found")
    if len(set(columns.values())) != len(columns):
        raise ValueError("One source column cannot be mapped to multiple fields")
    observations = []
    for i, record in enumerate(reader):
        if i >= max_rows:
            raise ValueError("CSV exceeds configured row limit")
        if None in record:
            raise ValueError(f"Malformed CSV row {i+1}")
        obs: dict[str, Any] = {"timestamp": record[columns["timestamp"]].strip(),
                               "zone_id": zone_id, "sensor_id": sensor_id}
        for key, header in columns.items():
            if key == "timestamp":
                continue
            raw = (record[header] or "").strip()
            if not raw:
                continue
            token = raw.translate(_DIGITS)
            if ',' in token or '/' in token:
                raise ValueError(f"Ambiguous decimal in row {i+1} field {key}")
            try:
                number = float(token)
            except (ValueError, TypeError) as exc:
                raise ValueError(f"Invalid numeric value in row {i+1} field {key}") from exc
            if not isfinite(number):
                raise ValueError(f"Nonfinite value in row {i+1} field {key}")
            obs[key] = number
        _reading(obs, i)
        observations.append(obs)
    if not observations:
        raise ValueError("CSV has no valid rows")
    return {"observations": observations,
            "adapter": "explicit_header_mapping_only_no_hardware_driver",
            "units": "all mapped columns must match the AGRINEST climate contract",
            "field_use_approved": False}
