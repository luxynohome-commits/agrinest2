import unittest
from native_bridge import reference_bank

class ReferenceBankTests(unittest.TestCase):
    def test_owner_formulas_are_available_with_qa_and_provenance(self):
        result = reference_bank()
        ids = {row["source_id"] for row in result["sources"]}
        self.assertGreaterEqual(len(result["formulas"]), 68)
        self.assertTrue(all(row["source_id"] in ids for row in result["formulas"]))
        cucumber = reference_bank("cucumber")["formulas"]
        self.assertTrue(cucumber)
        self.assertTrue(all(row["crop_en"] == "cucumber" for row in cucumber))
        self.assertEqual(reference_bank("unknown-crop")["formulas"], [])

    def test_pepper_ui_name_selects_owner_rows_and_profiles(self):
        owner = reference_bank("sweet_pepper")
        ui = reference_bank("bell_pepper")
        self.assertTrue(owner["formulas"])
        self.assertEqual(ui, owner)
        self.assertTrue(any(row["active_profile_id"] for row in ui["formulas"]))

    def test_draft_rejects_incomplete_or_wrongly_typed_context(self):
        from fastapi.testclient import TestClient
        from scientific_api import app
        client = TestClient(app)
        for payload in ({}, {"data": []}, {"data": {"profile_id": [], "user_confirmed_context": True}}):
            with self.subTest(payload=payload):
                response = client.post("/api/v1/research-profile/draft", json=payload)
                self.assertEqual(response.status_code, 422)

    def test_new_references_are_visible_but_not_solver_targets(self):
        from native_bridge import options, draft
        from fastapi import HTTPException
        rows = reference_bank("blueberry")["research_profiles"]
        trials = [r for r in rows if r["profile_id"].startswith("BLUEBERRY-2024-TABLE1-")]
        self.assertEqual(len(trials), 5)
        self.assertTrue(all(not r["selectable_for_research_draft"] for r in trials))
        t3 = next(r for r in trials if r["profile_id"].endswith("T3"))
        self.assertAlmostEqual(t3["reference_elemental_mg_l"]["NH4_N"], 7.3 * 14.0067, places=4)
        lettuce = next(r for r in reference_bank("lettuce")["research_profiles"]
                       if r["profile_id"] == "CORNELL-CEA-2013-LETTUCE-POND")
        self.assertEqual(lettuce["reference_elemental_mg_l"]["N_total"], 125)
        self.assertFalse(lettuce["selectable_for_research_draft"])
        self.assertFalse(any(r["id"] == lettuce["profile_id"]
                             for r in options("lettuce", "hydroponic_closed", "DWC")["options"]))
        with self.assertRaises(HTTPException) as error:
            draft({"data":{"profile_id":lettuce["profile_id"],"crop":"lettuce",
                           "system":"hydroponic_closed","substrate":"DWC",
                           "user_confirmed_context":True}})
        self.assertEqual(error.exception.status_code, 422)

    def test_selected_formula_is_bound_to_solver_context_and_revision(self):
        from native_bridge import draft, validate_formula_selection, eligible
        from copy import deepcopy
        context = {"crop":"bell_pepper","system":"soil_fertigation","substrate":"soil"}
        key = "GREENHOUSE-V5-2026-PEPPER-SOIL"
        data = draft({"data":{**context,"profile_id":key,"user_confirmed_context":True}})
        request = {"formulation":{**context,"growth_stage":"fruiting",
                    "targets":data["targets"],"targets_reference":data["targets_reference"]},
                   "formula_selection":{"profile_id":key,"revision_sha256":data["revision_sha256"],
                                        "user_confirmed_context":True}}
        self.assertEqual(validate_formula_selection(request)["profile_id"],key)
        self.assertFalse(validate_formula_selection(request)["stage_verified"])
        for field, value in (("crop","tomato"),("substrate","perlite"),("system","soilless_inert")):
            changed=deepcopy(request)
            changed["formulation"][field]=value
            with self.assertRaises(ValueError):
                validate_formula_selection(changed)
        changed=deepcopy(request)
        changed["formulation"]["targets"]["Ca"]["value_mg_l"] += 1
        with self.assertRaises(ValueError):
            validate_formula_selection(changed)
        changed["formula_selection"]["override_reference"]="expert review fixture"
        changed["formulation"]["targets_reference"]="expert review fixture"
        self.assertEqual(validate_formula_selection(changed)["origin"],"expert_override")
        changed=deepcopy(request)
        changed["formula_selection"]["revision_sha256"]="stale"
        with self.assertRaises(ValueError):
            validate_formula_selection(changed)
        staged={"crop":"bell_pepper","systems":["soil_fertigation"],"substrates":["soil"],
                "stages":["flowering"],"elemental_mg_l":{"Ca":80}}
        self.assertTrue(eligible(staged,**context,stage="flowering"))
        self.assertFalse(eligible(staged,**context,stage="fruiting"))

    def test_sqlite_delivered_solution_is_the_active_profile_source(self):
        from native_bridge import SQLITE_YARA_PROFILES, profiles, options, draft, reference_bank
        p=profiles()
        self.assertEqual(len(SQLITE_YARA_PROFILES),16)
        for source_id, profile_id in SQLITE_YARA_PROFILES.items():
            row=p[profile_id]
            self.assertEqual(row.get("bank_origin"),"sqlite_delivered_solution",source_id)
            self.assertFalse(row.get("source_only",False),source_id)
            self.assertEqual(row["source_record_id"],source_id)
            context={"crop":row["crop"],"system":row["systems"][0],"substrate":row["substrates"][0]}
            self.assertIn(profile_id,[r["id"] for r in options(**context)["options"]])
            loaded=draft({"data":{**context,"profile_id":profile_id,"user_confirmed_context":True}})
            self.assertEqual(loaded["targets"]["Ca"]["value_mg_l"],row["elemental_mg_l"]["Ca"])
        bank=reference_bank()
        active=[r for r in bank["formulas"] if r["selectable_for_research_draft"]]
        self.assertEqual(len(active),16)
        self.assertTrue(all(r["formula_type"]=="nutrient_solution" for r in active))
        self.assertTrue(all(not r["selectable_for_research_draft"] for r in bank["formulas"] if r["source_id"]=="UF-IFAS-CV216"))
        self.assertTrue(all(not r["selectable_for_research_draft"] for r in bank["formulas"] if r["formula_type"].startswith("soil_root_zone")))

    def test_formula_options_expose_source_and_context(self):
        from native_bridge import options
        rows=options("bell_pepper","soil_fertigation","soil","vegetative")["options"]
        row=next(r for r in rows if r["id"]=="GREENHOUSE-V5-2026-PEPPER-SOIL")
        self.assertTrue(row["source"])
        self.assertEqual(row["crop"],"bell_pepper")
        self.assertIn("soil_fertigation",row["systems"])
        self.assertIn("soil",row["substrates"])
        self.assertFalse(row["stage_verified"])
        self.assertEqual(row["source_record_id"],"YARA26-53")
        self.assertTrue(all(r["source_title"] for r in reference_bank()["formulas"]))


class IcebergNativeAcceptance(unittest.TestCase):
    def test_iceberg_aeroponic_profile_through_native_worker(self):
        from fastapi.testclient import TestClient
        from scientific_api import app
        from native_bridge import ELEMENTS

        client = TestClient(app)
        context = {"crop": "lettuce_iceberg", "system": "hydroponic_closed",
                   "substrate": "aeroponics", "stage": "vegetative"}
        key = "MARSIC-OSVALD-2002-ICEBERG-A"
        draft = client.post("/api/v1/research-profile/draft", json={"data": {
            **context, "profile_id": key, "user_confirmed_context": True}})
        self.assertEqual(draft.status_code, 200, draft.text)
        draft = draft.json()
        self.assertEqual(len(draft["targets"]), 12)
        self.assertNotIn("B", draft["targets"])
        salts = ["Potassium Nitrate", "Calcium Nitrate (ag grade)",
                 "Magnesium Sulfate (Heptahydrate)", "Mg Nitrate", "Potassium Sulfate",
                 "Potassium Monobasic Phosphate", "Ammonium Monobasic Phosphate",
                 "Ammonium Sulfate", "Iron EDDHA", "Copper EDTA", "Mn EDTA",
                 "Zn EDTA", "Sodium Molybdate (Dihydrate)"]
        result = client.post("/v1/nutrition/review", json={
            "formula_selection": {"profile_id": key, "revision_sha256": draft["revision_sha256"],
                                  "user_confirmed_context": True},
            "formulation": {**context, "growth_stage": context["stage"], "volume_l": 1000,
                            "targets": draft["targets"], "targets_reference": draft["targets_reference"],
                            "fertilizers": [{"id": name} for name in salts],
                            "water_mix": {"sources": [{"id": "test", "fraction": 1}]}},
            "lab_sources": {"test": {"human_confirmed": True, "lab_reference": "zero input engineering fixture",
                                     "observations": [{"analyte": k, "unit": "mg/L", "value": 0}
                                                      for k in ELEMENTS]}}})
        self.assertEqual(result.status_code, 200, result.text)
        dossier = result.json()["result"]["stages"]["nutrition_dossier"]
        self.assertGreater(sum(dossier["fertilizer_masses_kg"].values()), 0)
        self.assertIn("B", dossier["unspecified_targets"])
        self.assertFalse(result.json()["field_use_approved"])
        print("ICEBERG_NATIVE", dossier["fertilizer_masses_kg"], dossier["target_deviation_mg_l"])
