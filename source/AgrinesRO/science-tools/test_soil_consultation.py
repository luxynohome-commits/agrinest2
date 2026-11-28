import unittest
from soil_interpreter import diagnose_manual
from test_soil_expert import FIX
class ProfessionalReportTests(unittest.TestCase):
    def test_royan_declared_numeric_profile(self):
        from soil_consultation import laboratory_numeric_profile
        for case in FIX:
            result=diagnose_manual(case)["professional_report"]
            by={x["key"]:x for x in result["laboratory_numeric_profile"]}
            self.assertEqual(len(by),11)
            self.assertEqual(by["P"]["lower"],25)
            self.assertEqual(by["K"]["upper"],400)
            self.assertEqual(by["Zn"]["lab_named_toxicity_above"],4)
            self.assertTrue(all(x["confirmed_plant_toxicity_threshold"] is None for x in by.values()))
        r=diagnose_manual(FIX[2])["professional_report"]
        by={x["key"]:x for x in r["laboratory_numeric_profile"]}
        self.assertEqual(by["P"]["value"],202.67)
        self.assertIn("بیشبود",by["P"]["status_fa"])
        self.assertIn("آهکی",by["TNV"]["status_fa"])
        self.assertIn("عالی",by["OC"]["status_fa"])
        self.assertIn("سمیت",by["Mn"]["status_fa"])
        self.assertEqual(laboratory_numeric_profile(FIX[2]["measurements"],{}),[])
        row={"Zn":{"value":4,"unit":"mg/kg_dry_soil","method":"unknown"}}
        profile={"lab_reference_profile":"royan_report_examples"}
        self.assertIn("کفایت",laboratory_numeric_profile(row,profile)[0]["status_fa"])
        row["Zn"]["value"]=4.01
        self.assertIn("سمیت",laboratory_numeric_profile(row,profile)[0]["status_fa"])
        row["Zn"]["unit"]="mg/L"
        self.assertEqual(laboratory_numeric_profile(row,profile),[])
    def test_salari_specific_actions(self):
        r=diagnose_manual(FIX[2])["professional_report"]
        by={x["key"]:x for x in r["nutrients"]}
        self.assertEqual(by["P"]["value"],202.67)
        self.assertIn("MAP",by["P"]["do_fa"])
        self.assertIn("۱۲-۱۲-۳۶",by["K"]["do_fa"])
        self.assertTrue(by["Fe"]["conflict"])
        self.assertTrue(by["Mn"]["conflict"])
        self.assertIn("سولفات منگنز",by["Mn"]["do_fa"])
        self.assertTrue({"salinity","sodium","carbonate","method"}<={t["code"] for t in r["tasks"]})
        self.assertNotIn("organic",{t["code"] for t in r["tasks"]})
    def test_bahmani_low_organic(self):
        r=diagnose_manual(FIX[0])["professional_report"]
        self.assertIn("organic",{t["code"] for t in r["tasks"]})
        by={x["key"]:x for x in r["nutrients"]}
        self.assertIn("نیترات-N",by["N_total"]["do_fa"])
        self.assertIn("EDDHA",by["Fe"]["do_fa"])
    def test_no_fabricated_missing_nutrients(self):
        r=diagnose_manual({"measurements":{"EC":{"value":8,"unit":"dS/m","method":"saturated_paste_extract_25c"}}})["professional_report"]
        self.assertEqual(r["nutrients"],[])
        self.assertTrue(any(x["code"]=="salinity" for x in r["tasks"]))

    def test_one_assumption_and_direct_diagnosis(self):
        r=diagnose_manual(FIX[2])["professional_report"]
        self.assertTrue(r["method_note_fa"].startswith("با فرض صحت نمونه‌گیری"))
        by={x["key"]:x for x in r["nutrients"]}
        self.assertEqual(by["K"]["diagnosis_fa"],"بیشبود")
        self.assertEqual(by["K"]["reference_mode"],"provisional_assumed_method")
        self.assertIn("بیشبود",by["Mn"]["diagnosis_fa"])
        self.assertTrue(by["Mn"]["conflict"])
        self.assertTrue(all("غربالگری مشروط" not in n["diagnosis_fa"] for n in r["nutrients"]))

    def test_all_real_reports_nitrogen_and_texture(self):
        for case in FIX:
            with self.subTest(sample=case["sample_metadata"]["lab_number"]):
                r=diagnose_manual(case)["professional_report"]
                tasks={t["code"] for t in r["tasks"]}
                self.assertIn("texture_management",tasks)
                self.assertIn("nitrogen_budget",tasks)
                self.assertTrue({"organic","organic_maintenance"} & tasks)
                n=next(x for x in r["nutrients"] if x["key"]=="N_total")
                self.assertIn("ذخیره نیتروژن",n["diagnosis_fa"])
                self.assertIn("آمونیوم-N",n["do_fa"])
                self.assertIn("نه کفایت",r["summary_fa"])

    def test_synthetic_salinity_boundaries_and_no_fake_dose(self):
        for ec,expected in ((0.8,False),(3.9,False),(4,True),(12,True)):
            with self.subTest(ec=ec):
                out=diagnose_manual({"measurements":{"EC":{"value":ec,"unit":"dS/m","method":"saturated_paste_extract_25c"}}})
                r=out["professional_report"]
                codes=[x["code"] for x in r["tasks"]]
                self.assertEqual("leaching_sequence" in codes,expected)
                self.assertEqual(r["nutrients"],[])
                self.assertIsNone(out["numeric_fertilizer_recommendation"])
                if expected:
                    self.assertLess(codes.index("sodium"),codes.index("leaching_sequence"))
                    self.assertIn("زهکشی",next(x["do_fa"] for x in r["tasks"] if x["code"]=="leaching_sequence"))

    def test_joint_constraints_prioritized(self):
        r=diagnose_manual(FIX[2])["professional_report"]
        codes={t["code"] for t in r["tasks"]}
        self.assertTrue({"salt_nutrient_balance","induced_deficiency","cation_balance","organic_maintenance","leaching_sequence"}<=codes)
        self.assertIn("اولویت اجرایی",r["summary_fa"])

    def test_fine_and_coarse_texture_different_actions(self):
        def run(sand,silt,clay):
            report={"measurements":{k:{"value":v,"unit":"%","method":"hydrometer"} for k,v in (("sand",sand),("silt",silt),("clay",clay))}}
            r=diagnose_manual(report)["professional_report"]
            return next(x for x in r["tasks"] if x["code"]=="texture_management")
        coarse=run(80,10,10)
        fine=run(20,20,60)
        self.assertIn("تقسیط",coarse["do_fa"])
        self.assertIn("نفوذ",fine["do_fa"])
        self.assertNotEqual(coarse["do_fa"],fine["do_fa"])

    def test_conditional_management_calculations(self):
        from soil_consultation import management_calculations
        metrics={"expert_crop_salt_screen":{"threshold_ds_m":2.5},"salt_class":"saline"}
        inputs={"ecw_ds_m":1,"irrigation":"surface","drainage_confirmed":True,"net_water_mm":100,"n_requirement_kg_ha":80,"soil_n_credit_kg_ha":20,"water_n_mg_l":10,"irrigation_volume_m3_ha":1000,"fertilizer_n_percent":25}
        r=management_calculations({"management_inputs":inputs},metrics,[])
        self.assertAlmostEqual(r["maintenance_leaching_percent"],100/11.5)
        self.assertAlmostEqual(r["n_remaining_kg_ha"],50)
        self.assertAlmostEqual(r["n_product_equivalent_kg_ha"],200)
        for method in ("drip","sprinkler"):
            r=management_calculations({"management_inputs":dict(inputs,irrigation=method)},metrics,[])
            self.assertNotIn("maintenance_leaching_percent",r)
        self.assertNotIn("maintenance_leaching_percent",management_calculations({"management_inputs":inputs},dict(metrics,salt_class="sodic"),[]))
        self.assertNotIn("maintenance_leaching_percent",management_calculations({"management_inputs":inputs},metrics,[{"code":"metal_high_Pb"}]))
        with self.assertRaises(ValueError):
            management_calculations({"management_inputs":dict(inputs,fertilizer_n_percent=0)},metrics,[])
    def test_stage_general_and_missing_data(self):
        for stage in ("نشا","باردهی","رشد رویشی","قبل از کشت"):
            report=dict(FIX[0],crop="pepper",stage=stage)
            r=diagnose_manual(report)["professional_report"]
            self.assertIn("growth_stage",{x["code"] for x in r["tasks"]})
            self.assertNotIn("n_remaining_kg_ha",r["management_estimates"])
        self.assertIn("stage_required",{x["code"] for x in diagnose_manual(FIX[1])["professional_report"]["tasks"]})
