import unittest
from soil_interpreter import diagnose_manual
from test_soil_expert import FIX
class ProfessionalReportTests(unittest.TestCase):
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
