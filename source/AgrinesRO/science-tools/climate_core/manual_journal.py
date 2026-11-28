"""Complete manual snapshots in the existing independent climate database."""
from contextlib import closing
from datetime import datetime, timezone
import json
from pathlib import Path
import sqlite3

from .manual_entry import ManualClimateReading

def utc_key(value: str) -> str:
    dt = datetime.fromisoformat(value.replace("Z", "+00:00"))
    if dt.utcoffset() is None:
        raise ValueError("Timestamp must include UTC offset")
    return dt.astimezone(timezone.utc).isoformat(timespec="microseconds")

class ManualJournal:
    def __init__(self, db_path: str):
        if not db_path or db_path == ":memory:":
            raise ValueError("Persistent climate database path required")
        self.path = Path(db_path)
        self.path.parent.mkdir(parents=True, exist_ok=True)
        with closing(sqlite3.connect(self.path)) as db, db:
            db.execute("""CREATE TABLE IF NOT EXISTS climate_manual_readings (
                zone_id TEXT NOT NULL, station_id TEXT NOT NULL, timestamp_utc TEXT NOT NULL,
                payload_json TEXT NOT NULL, PRIMARY KEY(zone_id, station_id, timestamp_utc))""")

    def save(self, reading: ManualClimateReading) -> dict:
        data = reading.model_dump()
        key = (reading.zone_id.strip(), reading.station_id.strip() if reading.station_id else "", utc_key(reading.timestamp))
        encoded = json.dumps(data, ensure_ascii=False, allow_nan=False, sort_keys=True, separators=(",", ":"))
        with closing(sqlite3.connect(self.path)) as db, db:
            db.execute("INSERT OR IGNORE INTO climate_manual_readings VALUES (?,?,?,?)", (*key, encoded))
            existing = db.execute("SELECT payload_json FROM climate_manual_readings WHERE zone_id=? AND station_id=? AND timestamp_utc=?",key).fetchone()
            if existing[0] != encoded:
                raise ValueError("Reading already exists at this instant; conflicting overwrite forbidden")
        return {"stored": True, "storage": "local_sqlite", "identity": {"zone_id":key[0],"station_id":key[1],"timestamp_utc":key[2]}}

    def load(self, zone_id: str, station_id: str | None, start: str, end: str, limit: int) -> dict:
        if not zone_id.strip() or len(zone_id)>80 or (station_id is not None and (not station_id.strip() or len(station_id)>80)):
            raise ValueError("Invalid zone or station")
        if not 1 <= limit <= 5000:
            raise ValueError("Limit must be in 1..5000")
        lo,hi=utc_key(start),utc_key(end)
        if lo>=hi:
            raise ValueError("End must be after start")
        with closing(sqlite3.connect(self.path)) as db:
            rows=db.execute("""SELECT payload_json FROM climate_manual_readings WHERE zone_id=? AND station_id=?
                AND timestamp_utc>=? AND timestamp_utc<? ORDER BY timestamp_utc LIMIT ?""",
                (zone_id.strip(),station_id.strip() if station_id else "",lo,hi,limit+1)).fetchall()
        return {"readings":[json.loads(row[0]) for row in rows[:limit]], "truncated":len(rows)>limit,
                "source":"manual_entry", "storage":"local_sqlite"}
