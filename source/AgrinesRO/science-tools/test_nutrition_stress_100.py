"""100 individually named scenarios using real loopback HTTP and native Pascal.
Synthetic inputs are engineering fixtures, never field prescriptions.
Run: python -m unittest test_nutrition_stress_100 -v
"""
import hashlib
import json
import os
import math
import socket
import threading
import time
import unittest
from copy import deepcopy

import httpx
import uvicorn
from native_bridge import ELEMENTS, runtime, catalog
from npk_review import audit
from scientific_api import app

SALTS = [
    "Potassium Nitrate", "Calcium Nitrate (ag grade)", "Mg Nitrate",
    "Potassium Monobasic Phosphate", "Ammonium Monobasic Phosphate",
    "Magnesium Sulfate (Heptahydrate)", "Potassium Sulfate", "Ammonium Sulfate",
    "Iron DTPA", "Manganese Sulfate (Monohydrate) 32% Mn", "Zn EDTA",
    "Copper EDTA", "Sodium Molybdate (Dihydrate)",
]
# All values below are ELEMENTAL mg/L, explicitly synthetic.
WATERS = {
    "ro": {"Ca": 2, "Mg": 1, "Na": 5, "Cl": 6, "K": .5, "S": 1},
    "hard": {"Ca": 145, "Mg": 55, "Na": 45, "Cl": 85, "S": 48, "NO3_N": 12, "B": .2},
    "saline_boron": {"Ca": 65, "Mg": 32, "Na": 190, "Cl": 300, "S": 95, "B": 1.4},
    "well": {"Ca": 90, "Mg": 28, "Na": 75, "Cl": 110, "S": 35, "NO3_N": 18, "K": 5, "B": .35},
}
CONTEXTS = [
    ("pepper_soil", "bell_pepper", "soil_fertigation", "soil", "vegetative", "PEPPER-SOIL"),
    ("pepper_perlite", "bell_pepper", "soilless_inert", "perlite", "fruit_fill", "PEPPER-INERT"),
    ("pepper_coir", "bell_pepper", "soilless_organic", "cocopeat", "flowering", "PEPPER-ORGANIC"),
    ("tomato_perlite", "tomato", "soilless_inert", "perlite", "vegetative", "TOMATO-INERT"),
    ("tomato_soil", "tomato", "soil_fertigation", "soil", "fruit_set", "TOMATO-SOIL"),
    ("cucumber", "cucumber", "soilless_inert", "perlite", "vegetative", "CUCUMBER-INERT"),
    ("eggplant", "eggplant", "soilless_organic", "cocopeat", "flowering", "EGGPLANT-ORGANIC"),
    ("lettuce", "lettuce", "hydroponic_open", "DWC", "vegetative", "LETTUCE-AQUA"),
    ("blueberry_joel_context", "blueberry", "soilless_organic", "peat", "vegetative", "BLUEBERRY-ORGANIC"),
    ("pepper_harvest", "bell_pepper", "soil_fertigation", "soil", "harvest", "PEPPER-SOIL"),
]
# Joel is a test context label only; no cultivar-specific validation is asserted.
def panel(name):
    values = WATERS[name]
    return {"human_confirmed": True, "lab_reference": "SYNTHETIC " + name,
            "observations": [{"analyte": k, "unit": "mg/L", "value": values.get(k, 0)}
                             for k in ELEMENTS]}

def water(name):
    shares = {"ro": 1} if name == "ro" else {"hard": 1} if name == "hard" else (
        {"saline_boron": 1} if name == "saline_boron" else {"well": .35, "ro": .65})
    return {"sources": [{"id": k, "fraction": v} for k, v in shares.items()]}, {
        k: panel(k) for k in shares}

def stock(ids, channels, volume):
    factors = {t: 80 + i * 10 for i, t in enumerate(channels)}
    assignment = {s: channels[i % len(channels)] for i, s in enumerate(ids)}
    if len(channels) == 2:
        assignment = {s: channels[0] if s in ("Calcium Nitrate (ag grade)", "Potassium Nitrate",
                      "Mg Nitrate", "Iron DTPA") else channels[1] for s in ids}
    return {"same_water_basis": True, "assignment_mode": "manual",
            "dilution_factor_by_tank": factors,
            "capacity_l_by_tank": {t: volume / factors[t] * 1.1 for t in channels},
            "temperature_c_by_tank": {t: 15 + i for i, t in enumerate(channels)},
            "stock_water_reference": dict.fromkeys(channels, "synthetic same water basis"),
            "assignment": assignment}

class Stress(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.root, exe = runtime()
        cls.binary_hash = hashlib.sha256(exe.read_bytes()).hexdigest()
        bank = catalog()
        cls.salts = SALTS + [next(k for k, v in bank.items() if v["formula"] == "H3BO3")]
        if not set(cls.salts) <= set(bank):
            raise AssertionError("Required native salts missing")
        cls.sock = socket.socket()
        cls.sock.bind(("127.0.0.1", 0))
        cls.sock.listen(128)
        port = cls.sock.getsockname()[1]
        cls.server = uvicorn.Server(uvicorn.Config(app, log_level="warning", lifespan="off"))
        cls.thread = threading.Thread(target=cls.server.run, kwargs={"sockets": [cls.sock]}, daemon=True)
        cls.thread.start()
        cls.addClassCleanup(cls.stop_server)
        cls.client = httpx.Client(base_url=f"http://127.0.0.1:{port}", timeout=150)
        cls.addClassCleanup(cls.client.close)
        deadline = time.monotonic() + 20
        while not cls.server.started and time.monotonic() < deadline:
            time.sleep(.05)
        if not cls.server.started:
            raise AssertionError("HTTP server failed to start")
        ready = cls.client.get("/v1/readiness", params={"module": "nutrition_review"})
        if ready.status_code != 200 or ready.json()["backends"]["hydrobuddy"] != "executed":
            raise AssertionError("Native readiness failed: " + ready.text)

    @classmethod
    def stop_server(cls):
        cls.server.should_exit = True
        cls.thread.join(10)
        cls.sock.close()

    def post(self, path, payload, expected=200):
        r = self.client.post(path, json=payload)
        self.assertEqual(r.status_code, expected, r.text[:1500])
        return r.json()

    def request_for(self, context, water_name, volume):
        label, crop, system, substrate, stage, suffix = context
        profile = "GREENHOUSE-V5-2026-" + suffix
        c = dict(crop=crop, system=system, substrate=substrate)
        r = self.client.get("/api/v1/nutrition/formula-options", params={**c, "stage": stage})
        self.assertEqual(r.status_code, 200, r.text)
        self.assertIn(profile, [o["id"] for o in r.json()["options"]])
        draft = self.post("/api/v1/research-profile/draft", {"data": {
            **c, "stage": stage, "profile_id": profile, "user_confirmed_context": True}})
        mix, labs = water(water_name)
        return {"batch_id": label, "zone_id": "engineering-test", "water_input_contract": "farmer_v1",
                "accept_missing_targets": True, "accept_missing_water_elements": True,
                "formula_selection": {"profile_id": profile, "revision_sha256": draft["revision_sha256"],
                                      "user_confirmed_context": True},
                "formulation": {**c, "growth_stage": stage, "volume_l": volume,
                    "targets": draft["targets"], "targets_reference": draft["targets_reference"],
                    "fertilizers": [{"id": k} for k in self.salts], "water_mix": mix},
                "lab_sources": labs}

    def solve(self, req):
        res = self.post("/v1/nutrition/review", req)
        self.assertEqual(res["binary_sha256"], self.binary_hash)
        self.assertEqual(res["result"]["stages"]["hydrobuddy_reference"]["status"], "executed")
        self.assertFalse(res["field_use_approved"])
        self.assertFalse(res["final_prescription"])
        d = res["result"]["stages"]["nutrition_dossier"]
        self.assertEqual(res["target_provenance"]["profile_id"], req["formula_selection"]["profile_id"])
        self.assertEqual(d["final_solution_l"], req["formulation"]["volume_l"])
        self.assertEqual(set(d["modeled_elements_mg_l"]), set(ELEMENTS))
        self.assertEqual(set(d["fertilizer_masses_kg"]), set(self.salts))
        self.assertTrue(all(math.isfinite(x) and x >= 0 for x in d["fertilizer_masses_kg"].values()))
        self.assertTrue(all(math.isfinite(x) and x >= 0 for x in d["modeled_elements_mg_l"].values()))
        self.assertTrue(math.isfinite(d["estimated_ec_ds_m"]))
        self.assertIsNone(d["modeled_final_ph"])
        check = audit(req, d["fertilizer_masses_kg"], self.root, d["modeled_elements_mg_l"])
        # Append numerical evidence before assertions, including failing cases.
        evidence_path = os.environ.get("AGRINESRO_STRESS_REPORT")
        if evidence_path:
            with open(evidence_path, "a", encoding="utf-8") as stream:
                stream.write(json.dumps({
                    "test_id": self.id(), "request": req,
                    "native_binary_sha256": res["binary_sha256"],
                    "native_result": d, "independent_audit": check,
                }, ensure_ascii=False, allow_nan=False) + "\n")

        self.assertTrue(check["native_comparison_within_0_05_mg_l"], check["native_difference_mg_l"])
        # Regression: the API must not quantize small-batch masses to 1 mg.
        # Recomputed concentrations must agree with unrounded native outputs.
        if req["formulation"]["volume_l"] == 1:
            self.assertLessEqual(max(abs(v) for v in check["native_difference_mg_l"].values()), 0.001,
                                 check["native_difference_mg_l"])
        for k, row in d["water_target_comparison"].items():
            self.assertAlmostEqual(row["minimum_water_excess_mg_l"],
                                   max(0, row["reported_water_mg_l"] - row["target_mg_l"]))
            self.assertGreaterEqual(d["modeled_elements_mg_l"][k] + .05, row["reported_water_mg_l"])
            self.assertAlmostEqual(d["target_deviation_mg_l"][k],
                                   d["modeled_elements_mg_l"][k] - row["target_mg_l"])
        return d

    def exercise(self, context, water_name, volume, channels):
        req = self.request_for(context, water_name, volume)
        direct = self.solve(req)
        self.assertEqual(direct["prescription"]["mode"], "direct")
        if not channels:
            # On clean water test macro target fit independently of mass closure.
            # This is an engineering acceptance gate, not field approval.
            if water_name == "ro":
                for k in ("NO3_N", "NH4_N", "P", "K", "Mg", "Ca", "S"):
                    target = req["formulation"]["targets"][k]["value_mg_l"]
                    self.assertLessEqual(abs(direct["target_deviation_mg_l"][k]), max(3, .08 * target), k)
            return
        req["stock"] = stock(self.salts, channels, volume)
        d = self.solve(req)
        self.assertEqual(d["fertilizer_masses_kg"], direct["fertilizer_masses_kg"])
        self.assertEqual(d["modeled_elements_mg_l"], direct["modeled_elements_mg_l"])
        plan = d["stock_plan"]
        self.assertEqual(set(plan["tanks"]), set(channels))
        self.assertAlmostEqual(plan["carrier_water_l"] + sum(t["stock_used_l"] for t in plan["tanks"].values()), volume)
        self.assertAlmostEqual(plan["total_salt_g"], 1000 * sum(d["fertilizer_masses_kg"].values()))
        self.assertEqual(d["native_hydrobuddy_stock_delivery"]["status"], "native_mass_volume_plan_executed")
        assigned = {}
        for channel, tank in plan["tanks"].items():
            self.assertLessEqual(tank["stock_used_l"], tank["capacity_l"])
            self.assertAlmostEqual(tank["injection_l_per_m3_final"], 1000 / tank["factor"])
            for row in tank["fertilizers"]:
                self.assertNotIn(row["id"], assigned)
                assigned[row["id"]] = row["total_g"] / 1000
                self.assertEqual(req["stock"]["assignment"][row["id"]], channel)
                self.assertAlmostEqual(row["stock_g_l"], row["total_g"] / tank["stock_used_l"])
        self.assertEqual(set(assigned), set(self.salts))
        for k, value in assigned.items():
            self.assertAlmostEqual(value, direct["fertilizer_masses_kg"][k])
        screening = self.post("/v1/nutrition/tank-screen", {
            "weights_kg": d["fertilizer_masses_kg"], "working_l": volume,
            "tanks": {ch: {"water_l": t["stock_used_l"] * .98, "temperature_c": t["temperature_c"],
                           "weights_kg": {r["id"]: r["total_g"]/1000 for r in t["fertilizers"]}}
                      for ch, t in plan["tanks"].items()}})
        self.assertEqual(set(screening["tanks"]), set(channels))
        self.assertTrue(all(not t["mixture_verified"] for t in screening["tanks"].values()))

    def invalid(self, kind):
        req = self.request_for(CONTEXTS[0], "ro", 1000)
        f = req["formulation"]
        if kind == "negative_volume": f["volume_l"] = -1
        elif kind == "zero_volume": f["volume_l"] = 0
        elif kind == "negative_target": f["targets"]["Ca"]["value_mg_l"] = -1
        elif kind == "stale_formula": req["formula_selection"]["revision_sha256"] = "stale"
        elif kind == "wrong_crop": f["crop"] = "tomato"
        elif kind == "duplicate_salt": f["fertilizers"].append(f["fertilizers"][0])
        elif kind == "bad_fraction": f["water_mix"]["sources"][0]["fraction"] = .8
        elif kind == "unconfirmed_water": req["lab_sources"]["ro"]["human_confirmed"] = False
        elif kind == "tank_capacity":
            req["stock"] = stock(self.salts, "AB", 1000)
            req["stock"]["capacity_l_by_tank"]["A"] = .001
        elif kind == "tank_assignment":
            req["stock"] = stock(self.salts, "AB", 1000)
            req["stock"]["assignment"].pop(self.salts[0])
        self.post("/v1/nutrition/review", req, 422)

    def conversion(self, analyte, value, unit, key, expected, density=None):
        p = {"human_confirmed": True, "lab_reference": "synthetic units", "observations": [
            {"analyte": analyte, "value": value, "unit": unit}]}
        if density is not None: p["density_kg_l"] = density
        result = self.post("/api/v1/nutrition/water-preview", {
            "water_mix": {"sources": [{"id": "x", "fraction": 1}]}, "lab_sources": {"x": p}})
        self.assertAlmostEqual(result["native_water_input_mg_l"][key], expected, places=6)
        self.assertTrue(result["requires_missing_confirmation"])

# 10 crop/formula contexts x 4 waters x 2 delivery modes = 80.
# Tank channels alternate among 1, 2, 5 and 8; volumes span 1 to 50,000 L.
for i, context in enumerate(CONTEXTS):
    for j, water_name in enumerate(("ro", "hard", "saline_boron", "blend")):
        for mode in ("direct", "stock"):
            volume = (1, 100, 1000, 50000)[(i+j) % 4]
            channels = "" if mode == "direct" else ("A", "AB", "ABCDE", "ABCDEFGH")[(i+j) % 4]
            def run(self, c=context, w=water_name, v=volume, t=channels):
                self.exercise(c, w, v, t)
            setattr(Stress, f"test_{i*8+j*2+(mode=='stock')+1:03d}_{context[0]}_{water_name}_{mode}", run)

for i, kind in enumerate(("negative_volume","zero_volume","negative_target","stale_formula","wrong_crop",
                           "duplicate_salt","bad_fraction","unconfirmed_water","tank_capacity","tank_assignment"), 81):
    def run(self, k=kind): self.invalid(k)
    setattr(Stress, f"test_{i:03d}_reject_{kind}", run)

CONVERSIONS = [
    ("NO3", 62.0049, "mg/L", "NO3_N", 14.0067, None),
    ("NH4", 18.0385, "mg/L", "NH4_N", 14.0067, None),
    ("SO4", 96.06, "mg/L", "S", 32.065, None),
    ("PO4", 94.9714, "mg/L", "P", 30.9738, None),
    ("Ca", 2, "meq/L", "Ca", 40.078, None),
    ("Mg", 1, "mmol/L", "Mg", 24.305, None),
    ("K", 1000, "µmol/L", "K", 39.0983, None),
    ("B", 500, "ug/L", "B", .5, None),
    ("Na", 100, "ppm", "Na", 102, 1.02),
    ("Cl", 1, "mmol/L", "Cl", 35.45, None),
]
for i, row in enumerate(CONVERSIONS, 91):
    def run(self, args=row): self.conversion(*args)
    setattr(Stress, f"test_{i:03d}_units_{row[0]}", run)

assert unittest.defaultTestLoader.loadTestsFromTestCase(Stress).countTestCases() == 100
if __name__ == "__main__":
    unittest.main(verbosity=2)
