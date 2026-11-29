"""End-to-end acceptance: requires the compiled HydroBuddy Pascal worker."""
import unittest
from fastapi.testclient import TestClient
from native_bridge import catalog, runtime, ELEMENTS
from scientific_api import app

class NativeStockRuntime(unittest.TestCase):
    def test_direct_ab_eight_same_recipe(self):
        runtime()  # Fail, not skip, when executable is missing.
        bank=catalog()
        # Use exact identities and formulas from the shipped native DBF.
        materials = {
            "Potassium Nitrate": "KNO3",
            "Potassium Monobasic Phosphate": "KH2PO4",
            "Potassium Sulfate": "K2SO4",
            "Ammonium Chloride": "NH4Cl",
            "Ammonium Monobasic Phosphate": "(NH4)H2PO4",
            "Magnesium Sulfate (Heptahydrate)": "MgSO4.7H2O",
            "Calcium Nitrate (ag grade)": "5Ca(NO3)2.NH4NO3.10H2O",
            "Potassium Chloride": "KCl",
        }
        for name, formula in materials.items():
            self.assertIn(name, bank)
            self.assertEqual(bank[name]["formula"], formula, name)
        ids = list(materials)
        targets={"NO3_N":100,"NH4_N":10,"P":30,"K":150,"Mg":35,"Ca":100,"S":50,"Cl":5}
        request={"formulation":{"volume_l":1000,"targets":{k:{"value_mg_l":v} for k,v in targets.items()},
                    "fertilizers":[{"id":k} for k in ids],"water_mix":{"mode":"fixed","sources":[{"id":"well","fraction":1}]}},
                "lab_sources":{"well":{"human_confirmed":True,"lab_reference":"runtime acceptance fixture",
                    "observations":[{"analyte":k,"unit":"mg/L","value":0} for k in ELEMENTS]}}}
        client = TestClient(app)

        def post(route, payload):
            response = client.post("/v1/nutrition/" + route, json=payload)
            self.assertEqual(response.status_code, 200, response.text)
            return response.json()

        def recipe(payload):
            return post("review", payload)["result"]["stages"]["nutrition_dossier"]

        readiness = client.get("/v1/readiness", params={"module": "nutrition_review"})
        self.assertEqual(readiness.status_code, 200, readiness.text)
        self.assertEqual(readiness.json()["backends"]["hydrobuddy"], "executed")

        direct = recipe(request)
        from copy import deepcopy
        priced = deepcopy(request)
        f = priced["formulation"]
        f["price_context"] = {"currency": "IRR", "valuation_date": "2026-11-28"}
        for row in f["fertilizers"]:
            row["price_per_kg"] = 20
        f["water_mix"]["sources"][0]["price_per_m3"] = 7
        result = recipe(priced)
        self.assertEqual(result["fertilizer_masses_kg"], direct["fertilizer_masses_kg"])
        self.assertAlmostEqual(result["cost_report"]["total_batch_cost"],
                               sum(direct["fertilizer_masses_kg"].values()) * 20 + 7)
        del f["water_mix"]["sources"][0]["price_per_m3"]
        self.assertIsNone(recipe(priced)["cost_report"]["total_batch_cost"])
        self.assertNotIn("source_review", direct)
        self.assertNotIn("stock_screen", direct)
        self.assertEqual(direct["prescription"]["mode"], "direct")
        self.assertEqual(direct["prescription"]["fertilizer_masses_kg"], direct["fertilizer_masses_kg"])
        from npk_review import audit
        independent_source = audit(request, direct["fertilizer_masses_kg"], runtime()[0], direct["modeled_elements_mg_l"])
        self.assertEqual(len(independent_source["source_rows"]), len(ELEMENTS))
        self.assertEqual(set(independent_source["fertilizer_sources_mg_l"]), set(ids))
        for key in ("soil_context", "chemistry_feedback", "stock_delivery_audit", "stock_screen_water_l_by_tank"):
            rejected = deepcopy(request)
            if key == "soil_context":
                rejected["formulation"][key] = {}
            else:
                rejected[key] = {}
            self.assertEqual(client.post("/v1/nutrition/review", json=rejected).status_code, 422)

        from test_native_stock_contract import reference_stock_plan
        from native_bridge import STUDIO, stock_contract
        for channels in ("AB", "ABCDEFGH"):
            automatic = deepcopy(request)
            automatic["stock"] = {"same_water_basis": True, "assignment_mode": "optimize",
                "assignment": {}, "dilution_factor_by_tank": {t: 100+i for i,t in enumerate(channels)},
                "capacity_l_by_tank": {t: 20 for t in channels},
                "temperature_c_by_tank": {t: 20 for t in channels},
                "stock_water_reference": {t: "runtime acceptance fixture" for t in channels}}
            d = recipe(automatic)
            self.assertEqual(d["native_hydrobuddy_stock_delivery"]["status"], "native_mass_volume_plan_executed")
            self.assertEqual(d["fertilizer_masses_kg"], direct["fertilizer_masses_kg"])
            self.assertEqual(d["modeled_elements_mg_l"], direct["modeled_elements_mg_l"])
            self.assertEqual(d["estimated_ec_ds_m"], direct["estimated_ec_ds_m"])
            plan = d["stock_plan"]
            self.assertEqual(plan["assignment_mode"], "optimize")
            tanks, _ = stock_contract(automatic["stock"], ids, 1000)
            expected = reference_stock_plan(STUDIO, tanks, direct["fertilizer_masses_kg"], 1000)
            def placement(p):
                return {r["id"]: t for t, cfg in p["tanks"].items() for r in cfg["fertilizers"]}
            self.assertEqual(placement(plan), placement(expected))
            self.assertAlmostEqual(plan["carrier_water_l"], expected["carrier_water_l"])
            for t in channels:
                for key in ("stock_used_l", "combined_salt_g_l", "injection_l_per_m3_final"):
                    self.assertAlmostEqual(plan["tanks"][t][key], expected["tanks"][t][key])
                for r in plan["tanks"][t]["fertilizers"]:
                    self.assertAlmostEqual(r["total_g"], direct["fertilizer_masses_kg"][r["id"]]*1000)

        # A single available material exercises the real inventory route and solver.
        selected = ids[0]
        measured_request = {
            **request,
            "formulation": {
                **request["formulation"],
                "targets": {"NO3_N": {"value_mg_l": 25}},
                "fertilizers": [{"id": selected}],
            },
        }
        variant = post("inventory-variants", {
            "request": measured_request,
            "stock_kg": {selected: 10},
            "price_per_kg": {selected: 2},
            "element_limits": {
                "NO3_N": {"min_mg_l": 0, "max_mg_l": 50},
                "NH4_N": {"min_mg_l": 0, "max_mg_l": 1},
            },
            "currency": "USD",
            "max_variants": 1,
        })["variants"][0]
        self.assertGreater(variant["fertilizer_cost"], 0)
        self.assertAlmostEqual(variant["fertilizer_cost"], 2 * variant["fertilizer_masses_kg"][selected])
        for channels in ("AB","ABCDEFGH","H","ACF","ACDEGH","ABCDEFG"):
            request["stock"]={"same_water_basis":True,"assignment_mode":"manual",
                "dilution_factor_by_tank":{t:100+i for i,t in enumerate(channels)},
                "capacity_l_by_tank":{t:20 for t in channels},
                "temperature_c_by_tank":{t:20 for t in channels},
                "stock_water_reference":{t:"runtime acceptance fixture" for t in channels},
                "assignment":{k:channels[i%len(channels)] for i,k in enumerate(ids)}}
            d=recipe(request)
            self.assertNotIn("stock_screen", d)
            self.assertNotIn("source_review", d)
            self.assertEqual(d["prescription"]["stock_plan"], d["stock_plan"])
            self.assertEqual(d["prescription"]["mode"], "AB" if channels == "AB" else "multi_tank")
            plan=d["stock_plan"]; self.assertEqual(set(plan["tanks"]),set(channels))
            self.assertEqual(d["fertilizer_masses_kg"],direct["fertilizer_masses_kg"])
            self.assertEqual(d["modeled_elements_mg_l"],direct["modeled_elements_mg_l"])
            self.assertAlmostEqual(plan["carrier_water_l"]+sum(t["stock_used_l"] for t in plan["tanks"].values()),1000)
            self.assertAlmostEqual(sum(x["total_g"] for t in plan["tanks"].values() for x in t["fertilizers"]),sum(direct["fertilizer_masses_kg"].values())*1000)
            self.assertEqual(d["native_hydrobuddy_stock_delivery"]["status"],"native_mass_volume_plan_executed")
            self.assertEqual({x["id"] for t in plan["tanks"].values() for x in t["fertilizers"]},set(ids))

            stock_weights = {
                channel: {row["id"]: row["total_g"] / 1000 for row in tank["fertilizers"]}
                for channel, tank in plan["tanks"].items()
            }
            # Supply a measured water-volume fixture separately from finished stock.
            screening = post("tank-screen", {
                "weights_kg": d["fertilizer_masses_kg"],
                "tanks": {
                    channel: {
                        "water_l": tank["stock_used_l"] * 0.98,
                        "temperature_c": tank["temperature_c"],
                        "weights_kg": stock_weights[channel],
                    }
                    for channel, tank in plan["tanks"].items()
                },
                "working_l": 1000,
            })
            self.assertEqual(set(screening["tanks"]), set(channels))
            self.assertTrue(all(not t["mixture_verified"] for t in screening["tanks"].values()))

            delivery = post("independent-review", {
                "request": request,
                "same_water_basis": True,
                "stocks": {
                    channel: {
                        "finished_stock_l": tank["stock_used_l"],
                        "injection_l_per_m3_final": tank["injection_l_per_m3_final"],
                        "weights_kg": stock_weights[channel],
                    }
                    for channel, tank in plan["tanks"].items()
                },
            })
            for name, mass in direct["fertilizer_masses_kg"].items():
                self.assertAlmostEqual(delivery["delivered_weights_kg"][name], mass)
            for element in ELEMENTS:
                self.assertAlmostEqual(delivery["total_mg_l"][element],
                                       independent_source["total_mg_l"][element])

if __name__=="__main__":
    unittest.main()
