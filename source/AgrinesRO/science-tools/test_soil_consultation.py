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
