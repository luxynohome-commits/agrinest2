"""Exercise the page 53 fertigation column through the production HTTP and Pascal paths."""
import json
import unittest

from fastapi.testclient import TestClient
from native_bridge import ELEMENTS, STUDIO
from npk_review import materials
from scientific_api import app


class YaraPepperDelivery(unittest.TestCase):
    def test_page_53_all_delivery_modes(self):
        client = TestClient(app)
        context = {"crop": "bell_pepper", "system": "soil_fertigation", "substrate": "soil"}
        key = "GREENHOUSE-V5-2026-PEPPER-SOIL"
        options = client.get("/api/v1/nutrition/formula-options", params=context)
        options.raise_for_status()
        self.assertIn(key, [row["id"] for row in options.json()["options"]])
        response = client.post("/api/v1/research-profile/draft", json={"data": {
            **context, "profile_id": key, "user_confirmed_context": True}})
        response.raise_for_status()
        draft = response.json()
        expected = dict(NH4_N=13, NO3_N=118, K=156, Ca=80, Mg=24, S=32, P=16,
                        Fe=.28, Mn=.11, Zn=.065, B=.108, Cu=.019, Mo=0)
        self.assertEqual(draft["targets"], {k: {"value_mg_l": v} for k,v in expected.items()})

        # Example material inventory, independent of the printed stock weights.
        inventory = materials(STUDIO)
        groups = [["Calcium Nitrate (ag grade)"], ["Potassium Nitrate"],
                  ["Magnesium Sulfate (Heptahydrate)"], ["Ammonium Monobasic Phosphate"]]
        for element in ("Fe", "Mn", "Zn", "B", "Cu"):
            choices = sorted(name for name, row in inventory.items()
                             if not row["liquid"] and row["percent"][element] > 0
                             and all(row["percent"][k] == 0 for k in ("Fe","Mn","Zn","B","Cu","Mo")
                                     if k != element))
            self.assertTrue(choices, element)
            # Prefer the chelate class printed in the source for trace metals.
            chelates = [name for name in choices if "EDTA" in name.upper()]
            groups.append([(chelates or choices)[0]])
        ids = [group[0] for group in groups]
        water = dict.fromkeys(ELEMENTS, 0.)
        water.update(Ca=10., Mg=2., K=1.)
        request = {"formulation": {**context, "volume_l": 1000,
                   "targets": draft["targets"], "targets_reference": draft["targets_reference"],
                   "fertilizers": [{"id": name} for name in ids],
                   "water_mix": {"mode":"fixed", "sources":[{"id":"test","fraction":1}]}},
                   "formula_selection": {"profile_id": key, "revision_sha256": draft["revision_sha256"],
                                         "user_confirmed_context": True},
                   "lab_sources":{"test":{"human_confirmed":True,
                   "lab_reference":"engineering fixture, not a farm analysis",
                   "observations":[{"analyte":k,"unit":"mg/L","value":v} for k,v in water.items()]}}}
        baseline = None
        for mode, layout in (("direct", ""), ("A", "A" * len(ids)), ("AB", "ABBBAAABA"), ("ABCDEFGH", "ABCDEFGHH")):
            payload = dict(request)
            if layout:
                payload["stock"] = {"same_water_basis": True, "assignment_mode":"manual",
                    "assignment":dict(zip(ids,layout)),
                    "dilution_factor_by_tank":dict.fromkeys(mode,100),
                    "capacity_l_by_tank":dict.fromkeys(mode,10),
                    "temperature_c_by_tank":dict.fromkeys(mode,20),
                    "stock_water_reference":dict.fromkeys(mode,"same engineering fixture")}
            result = client.post("/v1/nutrition/review", json=payload)
            self.assertEqual(result.status_code, 200, result.text)
            output = result.json()
            self.assertEqual(output["target_provenance"]["profile_id"], key)
            d = output["result"]["stages"]["nutrition_dossier"]
            self.assertEqual(d["final_solution_l"], 1000)
            masses = d["fertilizer_masses_kg"]
            self.assertGreater(sum(masses.values()), 0)
            self.assertLessEqual(abs(d["target_deviation_mg_l"]["Zn"]), .005)
            if not layout:
                baseline = d
            else:
                self.assertEqual(masses, baseline["fertilizer_masses_kg"])
                self.assertEqual(d["modeled_elements_mg_l"], baseline["modeled_elements_mg_l"])
                plan = d["stock_plan"]
                self.assertEqual(set(plan["tanks"]), set(mode))
                self.assertAlmostEqual(plan["carrier_water_l"], 1000 - 10*len(mode))
                self.assertAlmostEqual(plan["total_salt_g"], 1000*sum(masses.values()))
            print("PAGE53_DELIVERY", json.dumps({"mode": mode, "kg": masses,
                  "residual_mg_l":d["target_deviation_mg_l"], "stock":d.get("stock_plan")}))
