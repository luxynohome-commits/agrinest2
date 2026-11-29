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

    def test_native_formula_conversion_all_active_records(self):
        import json
        from native_bridge import (BANKS, SQLITE_YARA_PROFILES, YARA_REQUIRED, YARA_TRACE,
                                   formula_rows, profiles, yara_conversion_input, yara_sqlite_targets)
        old=json.loads((BANKS/"science-tools/engines/agrinest_science/data/research_profiles.json").read_text(encoding="utf-8"))
        rows,blocked=formula_rows()
        loaded=profiles()
        count=0
        for source_id,profile_id in SQLITE_YARA_PROFILES.items():
            with self.subTest(source_id=source_id):
                row=rows[source_id]
                raw=json.loads(row["nutrients_json"])
                inputs=yara_conversion_input(row,old[profile_id],blocked)
                native=yara_sqlite_targets(row,old[profile_id],blocked)
                self.assertEqual(native,loaded[profile_id]["elemental_mg_l"])
                self.assertTrue(set(YARA_REQUIRED)<=set(native))
                for operation in inputs:
                    k=operation[1]
                    expected=float(raw[k]["mg_or_ug_per_L"])/(1000 if k in YARA_TRACE else 1)
                    self.assertAlmostEqual(native[k],expected,places=9)
                    self.assertAlmostEqual(native[k],old[profile_id]["elemental_mg_l"][k],places=9)
                    count+=1
        self.assertGreaterEqual(count,208)
        print("Native formula bank parity:",len(SQLITE_YARA_PROFILES),"profiles,",count,"element values",flush=True)

    def test_formula_conversion_fails_closed_without_native_engine(self):
        from unittest.mock import patch
        from fastapi import HTTPException
        from native_bridge import profiles
        with patch("native_bridge.native_math",side_effect=RuntimeError("worker unavailable")):
            with self.assertRaises(HTTPException) as error:
                profiles()
        self.assertEqual(error.exception.status_code,503)
