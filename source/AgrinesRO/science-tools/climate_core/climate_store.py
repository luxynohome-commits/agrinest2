"""Optional local SQLite climate journal, for offline mobile/desktop sync adapters.

Explicit file path, no cloud, no hardware credentials and no automatic actuators.
"""
from __future__ import annotations

from datetime import timezone
from pathlib import Path
import json
import sqlite3

from .climate_monitor import _reading, _stamp, MAX_OBSERVATIONS


class ClimateStore:
    def __init__(self, db_path: str | Path):
        self.path = Path(db_path)
        if str(db_path) in (":memory:", ""):
            raise ValueError("ClimateStore requires a persistent local path")
        self.path.parent.mkdir(parents=True, exist_ok=True)
        with sqlite3.connect(self.path) as connection:
            connection.execute("""CREATE TABLE IF NOT EXISTS climate_observations (
               zone_id TEXT NOT NULL, sensor_id TEXT NOT NULL, timestamp_utc TEXT NOT NULL,
               payload_json TEXT NOT NULL,
               PRIMARY KEY (zone_id,sensor_id,timestamp_utc))""")
            connection.execute("""CREATE INDEX IF NOT EXISTS climate_observation_time
               ON climate_observations(timestamp_utc)""")

    def append(self, observations: list[dict]) -> dict:
        if not isinstance(observations, list) or not 1 <= len(observations) <= MAX_OBSERVATIONS:
            raise ValueError("Provide a bounded nonempty observation list")
        rows = []
        for i, raw in enumerate(observations):
            o = _reading(raw, i)
            # Normalize to UTC only for database identity. Preserve original offset in the saved payload.
            ts = o["_timestamp"].astimezone(timezone.utc).isoformat()
            rows.append((o["zone_id"], o["sensor_id"], ts,
                         json.dumps(raw, ensure_ascii=False, allow_nan=False, separators=(",", ":"))))
        if len({x[:3] for x in rows}) != len(rows):
            raise ValueError("Duplicate zone, sensor and timestamp within request")
        try:
            with sqlite3.connect(self.path) as connection:
                connection.executemany("""INSERT INTO climate_observations
                    (zone_id,sensor_id,timestamp_utc,payload_json) VALUES (?,?,?,?)""", rows)
        except sqlite3.IntegrityError as exc:
            raise ValueError("Observation already stored; overwriting historical readings is prohibited") from exc
        return {"stored": len(rows), "storage": "local_sqlite", "field_use_approved": False}

    def get(self, *, zone_id: str, sensor_id: str, start: str, end: str,
            limit: int = 1000) -> list[dict]:
        if not isinstance(zone_id, str) or not zone_id.strip() or not isinstance(sensor_id, str) or not sensor_id.strip():
            raise ValueError("zone_id and sensor_id are required")
        if isinstance(limit, bool) or not isinstance(limit, int) or not 1 <= limit <= MAX_OBSERVATIONS:
            raise ValueError("limit must be an integer in 1..5000")
        start_ts = _stamp(start, "start").astimezone(timezone.utc)
        end_ts = _stamp(end, "end").astimezone(timezone.utc)
        if end_ts <= start_ts:
            raise ValueError("end must be after start")
        with sqlite3.connect(self.path) as connection:
            rows = connection.execute("""SELECT payload_json FROM climate_observations
                WHERE zone_id=? AND sensor_id=? AND timestamp_utc>=? AND timestamp_utc<?
                ORDER BY timestamp_utc ASC LIMIT ?""",
                (zone_id, sensor_id, start_ts.isoformat(), end_ts.isoformat(), limit)).fetchall()
        return [json.loads(x[0]) for x in rows]
