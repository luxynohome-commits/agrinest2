"""Exercise Yara soil-pepper fertigation with sample 21666 on the real worker."""
import json
import unittest
from native_bridge import draft, runtime, water_panel, MASS, SPECIES, STUDIO, dbf, field
from scientific_api import nutrition
from npk_review import audit

class PepperWaterAcceptance(unittest.TestCase):
    def test_water_units(self):
        def panel(value, analyte, unit, density=None):
            result={"human_confirmed":True,"lab_reference":"unit regression",
                    "observations":[{"analyte":analyte,"value":value,"unit":unit}]}
            if density is not None: result["density_kg_l"]=density
            return water_panel(result)[0]
        self.assertAlmostEqual(panel(1000,"NO3","µmol/L")["NO3_N"],14.0067,places=6)
        self.assertAlmostEqual(panel(1000,"SO4","µmol/L")["S"],32.065,places=6)
        self.assertAlmostEqual(panel(1000,"Ca","µmol/L")["Ca"],40.078,places=6)
        self.assertAlmostEqual(panel(10,"B","ppm")["B"],10,places=6)
        self.assertAlmostEqual(panel(10,"B","ppm",1.02)["B"],10.2,places=6)
        with self.assertRaises(ValueError): panel(1,"B","ppm",0)

    def test_sulfate_and_sulfur_bases_in_preview(self):
        from fastapi.testclient import TestClient
        from scientific_api import app

        client = TestClient(app)
        path = "/api/v1/nutrition/water-preview"
        panel = {
            "human_confirmed": True, "lab_reference": "21666 sulfur basis",
            "observations": [],
        }
        request = {
            "water_mix": {"sources": [{"id": "sample", "fraction": 1}]},
            "lab_sources": {"sample": panel},
        }
        sulfur = 125 * MASS["SO4-S"] / MASS["SO4"]
        for analyte, amount in (("SO4", 125), ("SO4-S", sulfur), ("S", sulfur)):
            with self.subTest(analyte=analyte):
                observation = {"analyte": analyte, "value": amount, "unit": "mg/L"}
                panel["observations"] = [observation]
                response = client.post(path, json=request)
                self.assertEqual(response.status_code, 200, response.text)
                result = response.json()
                self.assertAlmostEqual(result["native_water_input_mg_l"]["S"], sulfur)
                self.assertEqual(result["sources"][0]["laboratory_panel"]["observations"], [observation])
        panel["observations"].append({"analyte": "SO4", "value": 125, "unit": "mg/L"})
        response = client.post(path, json=request)
        self.assertEqual(response.status_code, 422)
        self.assertIn("Duplicate elemental water reading: S", response.json()["detail"])

    def test_ec_temperature_basis(self):
        from fastapi.testclient import TestClient
        from scientific_api import app

        client = TestClient(app)
        ec = {"analyte": "EC", "value": 600, "unit": "µS/cm"}
        panel = {"human_confirmed": True, "lab_reference": "engineering fixture",
                 "temperature_c": 35, "observations": [
                     {"analyte": "S", "unit": "mg/L", "value": 32}, ec]}
        payload = {"water_mix": {"sources": [{"id": "water", "fraction": 1}]},
                   "lab_sources": {"water": panel}}
        url = "/api/v1/nutrition/water-preview"
        for basis, expected in (("unknown", None), ("at_25c", .6), ("raw", None)):
            ec["temperature_basis"] = basis
            out = client.post(url, json=payload)
            self.assertEqual(out.status_code, 200, out.text)
            self.assertEqual(out.json()["sources"][0]["conductivity"]["ec_25c_ds_m"], expected)
        ec.update(linear_coefficient_pct_per_c=2, coefficient_reference="test coefficient")
        for temp, expected in ((15, .75), (25, .60), (35, .50)):
            panel["temperature_c"] = temp
            out = client.post(url, json=payload)
            self.assertEqual(out.status_code, 200, out.text)
            self.assertAlmostEqual(out.json()["sources"][0]["conductivity"]["ec_25c_ds_m"], expected)
            self.assertEqual(out.json()["native_water_input_mg_l"]["S"], 32)
        ec["temperature_basis"] = "at_25c"
        self.assertEqual(client.post(url, json=payload).status_code, 422)

    def test_sample_21666(self):
        context={"crop":"bell_pepper","system":"soil_fertigation","substrate":"soil"}
        key="GREENHOUSE-V5-2026-PEPPER-SOIL"
        loaded=draft({"data":{**context,"profile_id":key,"stage":"vegetative","user_confirmed_context":True}})
        targets=loaded["targets"]
        self.assertEqual(targets["Ca"]["value_mg_l"],80)
        self.assertEqual(targets["S"]["value_mg_l"],32)
        self.assertEqual(targets["B"]["value_mg_l"],.108)
        # Non-detects are omitted from the numeric panel; this is the lower-bound scenario.
        water = {"Ca":30,"Mg":14.4,"Na":57.5,"Cl":46.2,"CO3":0,"HCO3":73.2,"SO4":125,"NO3_N":3.9,"P":.01,"K":2.3,"Fe":.012,"Zn":.017,"Cu":.003,"B":.60}
        salts = ["Potassium Nitrate","Calcium Nitrate (ag grade)","Mg Nitrate","Potassium Monobasic Phosphate","Ammonium Monobasic Phosphate","Iron DTPA","Manganese Sulfate (Monohydrate) 32% Mn","Zn EDTA","Copper EDTA"]
        request = {"formula_selection":{"profile_id":key,"revision_sha256":loaded["revision_sha256"],"user_confirmed_context":True},
                   "formulation":{**context,"growth_stage":"vegetative","targets_reference":loaded["targets_reference"],"volume_l":1000,"targets":targets,"fertilizers":[{"id":s} for s in salts],"water_mix":{"sources":[{"id":"sample","fraction":1}]}},
                   "lab_sources":{"sample":{"human_confirmed":True,"lab_reference":"21666; pH 6.00, EC 0.48 dS/m; NH3-N trace, Mn <0.01 mg/L; Mo unreported","observations":[{"analyte":k,"value":v,"unit":"mg/L"} for k,v in water.items()]}}}
        direct = None
        for channels in ("","A","AB","ABC","ABCDEFGH"):
            if channels:
                request["stock"]={"same_water_basis":True,"assignment_mode":"manual",
                    "dilution_factor_by_tank":dict.fromkeys(channels,100),"capacity_l_by_tank":dict.fromkeys(channels,15),
                    "temperature_c_by_tank":dict.fromkeys(channels,20),"stock_water_reference":dict.fromkeys(channels,"sample 21666"),
                    "assignment":{s:("A" if channels=="A" else channels[i%len(channels)] if len(channels)==8 else ("C" if len(channels)==3 and i==6 else "B" if i in (3,4,6) else "A")) for i,s in enumerate(salts)}}
            result=nutrition(request)["result"]["stages"]["nutrition_dossier"]
            comparison = result["water_target_comparison"]
            self.assertAlmostEqual(comparison["S"]["reported_water_mg_l"], 125 * 32.065 / 96.06)
            self.assertAlmostEqual(comparison["S"]["minimum_water_excess_mg_l"], 125 * 32.065 / 96.06 - 32)
            self.assertAlmostEqual(comparison["B"]["minimum_water_excess_mg_l"], .492)
            self.assertEqual(comparison["B"]["unreported_sources"], [])
            self.assertEqual(comparison["Mn"]["unreported_sources"], ["sample"])
            masses=result["fertilizer_masses_kg"]
            # Same physical sample, alternative reported units, same native
            # solver and independent source ledger in every delivery mode.
            for unit in ("ppm", "µmol/L"):
                with self.subTest(mode=channels or "direct", water_unit=unit):
                    alternate = json.loads(json.dumps(request))
                    panel = alternate["lab_sources"]["sample"]
                    if unit == "ppm":
                        panel["density_kg_l"] = 1.02
                    for row in panel["observations"]:
                        analyte = row["analyte"]
                        if analyte not in MASS:
                            continue
                        row["value"] = (row["value"]/1.02 if unit == "ppm"
                                        else row["value"]*1000/MASS[analyte])
                        row["unit"] = unit
                    converted = nutrition(alternate)["result"]["stages"]["nutrition_dossier"]
                    self.assertEqual(set(converted["fertilizer_masses_kg"]), set(masses))
                    for salt, mass in masses.items():
                        self.assertAlmostEqual(converted["fertilizer_masses_kg"][salt], mass, places=6)
                    for element, value in result["modeled_elements_mg_l"].items():
                        self.assertAlmostEqual(converted["modeled_elements_mg_l"][element], value, places=3)
                    self.assertTrue(audit(alternate, converted["fertilizer_masses_kg"], runtime()[0], converted["modeled_elements_mg_l"])["native_comparison_within_0_05_mg_l"])
            # Independent scientific acceptance: don't accept a mass-balanced
            # solution if the avoidable P/K error from clipping reappears.
            modeled = result["modeled_elements_mg_l"]
            self.assertTrue(all(v >= 0 for v in masses.values()))
            self.assertLess(abs(modeled["P"]-targets["P"]["value_mg_l"]), 2.0)
            self.assertLess(abs(modeled["K"]-targets["K"]["value_mg_l"]), 2.0)
            # Water alone supplies more elemental sulfur than the target.
            self.assertGreaterEqual(modeled["S"], 125*32.065/96.061-0.05)

            print("SAMPLE21666",channels or "direct",json.dumps({"kg":masses,"mg_l":result["modeled_elements_mg_l"],"stock":result.get("stock_plan")},ensure_ascii=True))
            if direct is None:
                direct=masses
            self.assertEqual(masses,direct)
            self.assertAlmostEqual(result["modeled_elements_mg_l"]["B"],.60,places=3)
            source=audit(request, result["fertilizer_masses_kg"], runtime()[0], result["modeled_elements_mg_l"])
            self.assertTrue(source["native_comparison_within_0_05_mg_l"],source["native_difference_mg_l"])
            warning=next(w for w in source["nutrient_warnings"] if w["element"]=="B")
            self.assertAlmostEqual(warning["unavoidable_water_excess_mg_l"],.492,places=6)
            self.assertAlmostEqual(warning["additional_fertilizer_mg_l"],0,places=6)
            boron=next(r for r in source["source_rows"] if r["element"]=="B")
            self.assertAlmostEqual(boron["water_excess_mg_l"],.492,places=6)
            self.assertAlmostEqual(boron["fertilizer_mg_l"],0,places=6)
            if channels:
                plan=result["stock_plan"]
                self.assertEqual(set(plan["tanks"]),set(channels))
                self.assertAlmostEqual(plan["carrier_water_l"]+sum(t["stock_used_l"] for t in plan["tanks"].values()),1000)
                self.assertAlmostEqual(plan["total_salt_g"],sum(masses.values())*1000)

    def test_native_resh_lettuce(self):
        # Read the original HydroBuddy preset, not a copied Yara target.
        _, fields, rows = dbf(STUDIO/"formulations_win.dbf")
        title = "Lettuce General (Howard Resh)"
        row = next(r for r in rows if field(r,fields,"NAME") == title)
        self.assertEqual(field(row,fields,"UNITS"),"ppm")
        keys = {"NO3_N":"N (NO3-)","NH4_N":"N (NH4+)","P":"P","K":"K",
                "Mg":"MG","Ca":"CA","S":"S","Fe":"FE","Mn":"MN","Zn":"ZN",
                "B":"B","Cu":"CU","Mo":"MO"}
        # Legacy HydroBuddy ppm uses the dilute-solution mg/L convention.
        targets = {k:{"value_mg_l":float(field(row,fields,v))} for k,v in keys.items()}
        self.assertEqual(targets["NO3_N"]["value_mg_l"],165)
        self.assertEqual(targets["NH4_N"]["value_mg_l"],15)
        water = {"Ca":30,"Mg":14.4,"Na":57.5,"Cl":46.2,"CO3":0,"HCO3":73.2,
                 "SO4":125,"NO3_N":3.9,"P":.01,"K":2.3,"Fe":.012,"Zn":.017,"Cu":.003,"B":.60}
        salts = ["Potassium Nitrate","Calcium Nitrate (ag grade)","Mg Nitrate",
                 "Potassium Monobasic Phosphate","Ammonium Monobasic Phosphate",
                 "Iron DTPA","Manganese Sulfate (Monohydrate) 32% Mn","Zn EDTA",
                 "Copper EDTA","Magnesium Sulfate (Heptahydrate)","Potassium Sulfate",
                 "Ammonium Sulfate","Sodium Molybdate (Dihydrate)"]
        request = {"formulation":{"volume_l":1000,"targets":targets,
                   "targets_reference":"HydroBuddy formulations_win.dbf: "+title,
                   "fertilizers":[{"id":s} for s in salts],
                   "water_mix":{"sources":[{"id":"sample","fraction":1}]}},
                   "lab_sources":{"sample":{"human_confirmed":True,
                   "lab_reference":"21666; NH3-N trace, Mn <0.01 mg/L; Mo unreported",
                   "observations":[{"analyte":k,"value":v,"unit":"mg/L"} for k,v in water.items()]}}}
        direct = None
        direct_elements = None
        for channels in ("","A","AB","ABC","ABCDEFGH"):
            with self.subTest(channels=channels or "direct"):
                if channels:
                    assignment={s:("A" if i in (0,1,2,5) else "B") for i,s in enumerate(salts)}
                    if channels == "A":
                        assignment = dict.fromkeys(salts, "A")
                    elif len(channels)>2:
                        for i,s in enumerate(salts):
                            if assignment[s]!="A":
                                assignment[s]=channels[1+(i%(len(channels)-1))]
                    request["stock"]={"same_water_basis":True,"assignment_mode":"manual",
                        "dilution_factor_by_tank":dict.fromkeys(channels,100),
                        "capacity_l_by_tank":dict.fromkeys(channels,15),
                        "temperature_c_by_tank":dict.fromkeys(channels,20),
                        "stock_water_reference":dict.fromkeys(channels,"sample 21666"),
                        "assignment":assignment}
                result=nutrition(request)["result"]["stages"]["nutrition_dossier"]
                masses=result["fertilizer_masses_kg"]
                elements=result["modeled_elements_mg_l"]
                source=audit(request, result["fertilizer_masses_kg"], runtime()[0], result["modeled_elements_mg_l"])
                print("NATIVE_RESH_LETTUCE",channels or "direct",json.dumps({
                    "targets":targets,"kg":masses,"mg_l":elements,
                    "deviation_mg_l":result["target_deviation_mg_l"],
                    "warnings":source["nutrient_warnings"],"stock":result.get("stock_plan")},ensure_ascii=True))
                self.assertTrue(all(v>=0 for v in masses.values()))
                self.assertTrue(source["native_comparison_within_0_05_mg_l"],source["native_difference_mg_l"])
                self.assertAlmostEqual(elements["B"],.60,places=3)
                warning=next(w for w in source["nutrient_warnings"] if w["element"]=="B")
                self.assertAlmostEqual(warning["unavoidable_water_excess_mg_l"],.10,places=6)
                self.assertAlmostEqual(warning["additional_fertilizer_mg_l"],0,places=6)
                if direct is None:
                    direct,direct_elements=masses,elements
                self.assertEqual(masses,direct)
                self.assertEqual(elements,direct_elements)
                if channels:
                    plan=result["stock_plan"]
                    self.assertEqual(set(plan["tanks"]),set(channels))
                    self.assertAlmostEqual(plan["carrier_water_l"]+sum(t["stock_used_l"] for t in plan["tanks"].values()),1000)
                    self.assertAlmostEqual(plan["total_salt_g"],sum(masses.values())*1000)

    def test_phosphorus_and_sulfur_are_both_targets(self):
        # Orthogonal positive demands: silently dropping either row must fail.
        salts = ["Potassium Monobasic Phosphate", "Potassium Sulfate"]
        targets = {"P":{"value_mg_l":31.0}, "S":{"value_mg_l":32.0}}
        request = {"formulation":{"volume_l":1000,"targets":targets,
                   "targets_reference":"Synthetic numerical regression; not a crop recipe",
                   "fertilizers":[{"id":s} for s in salts],
                   "water_mix":{"sources":[{"id":"zero","fraction":1}]}},
                   "lab_sources":{"zero":{"human_confirmed":True,
                   "lab_reference":"Synthetic zero-P/S water regression",
                   "observations":[{"analyte":k,"value":0,"unit":"mg/L"} for k in ("P","S","K")]}}}
        direct = None
        for channels in ("","A","AB","ABC","ABCDEFGH"):
            with self.subTest(channels=channels or "direct"):
                if channels:
                    request["stock"]={"same_water_basis":True,"assignment_mode":"manual",
                        "dilution_factor_by_tank":dict.fromkeys(channels,100),
                        "capacity_l_by_tank":dict.fromkeys(channels,15),
                        "temperature_c_by_tank":dict.fromkeys(channels,20),
                        "stock_water_reference":dict.fromkeys(channels,"synthetic zero-P/S water"),
                        "assignment":{salts[0]:channels[0],salts[1]:channels[-1]}}
                result=nutrition(request)["result"]["stages"]["nutrition_dossier"]
                for k in targets:
                    self.assertAlmostEqual(result["modeled_elements_mg_l"][k],targets[k]["value_mg_l"],delta=.01)
                self.assertTrue(audit(request, result["fertilizer_masses_kg"], runtime()[0], result["modeled_elements_mg_l"])["native_comparison_within_0_05_mg_l"])
                if direct is None:
                    direct=result["fertilizer_masses_kg"]
                self.assertEqual(result["fertilizer_masses_kg"],direct)
