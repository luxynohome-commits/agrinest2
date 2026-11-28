"""Regression using anonymized manually transcribed soil laboratory values."""
import unittest
import json
from soil_interpreter import diagnose_manual

def sample():
    def r(v,u,m,s=None):
        return dict(value=v,unit=u,method=m,lab_status=s)
    return {"profile":"iran_calcareous_olsen","measurements":{
        "EC":r(33,"dS/m","saturated_paste_extract_25c","saline"),
        "pH":r(7.34,"pH","saturated_paste_extract","alkaline"),
        "OC":r(.82,"%","walkley_black","low"),
        "N_total":r(.08,"%","kjeldahl","low"),
        "P":r(53.28,"mg/kg_dry_soil","olsen","high"),
        "K":r(860,"mg/kg_dry_soil","unknown","high"),
        "Zn":r(3.44,"mg/kg_dry_soil","unknown","adequate"),
        "Fe":r(1.18,"mg/kg_dry_soil","unknown","adequate"),
        "Cu":r(.64,"mg/kg_dry_soil","unknown","low"),
        "Mn":r(1.88,"mg/kg_dry_soil","unknown","low"),
        "TNV":r(19,"%","back_titration","noncalcareous"),
        "sand":r(57,"%","hydrometer"),
        "clay":r(18.5,"%","hydrometer"),
        "silt":r(24.5,"%","hydrometer")}}

class SoilDiagnosisTests(unittest.TestCase):
    def test_real_sample_priority_and_conflicts(self):
        result=diagnose_manual(sample())
        self.assertEqual(result["findings"][0]["code"],"salinity")
        codes={f["code"] for f in result["findings"]}
        self.assertTrue({"carbonate_label_conflict","nutrient_P","unverified_K","unverified_Fe",
                         "unverified_Mn","unverified_Cu","unverified_Zn","depth_missing",
                         "missing_crop","missing_stage","texture_sum_ok","sodicity_unknown"} <= codes)
        review = {row["element"]: row for row in result["nutrient_review"]}
        self.assertEqual(set(review), {"P", "K", "N", "Ca", "S", "B"})
        self.assertIn("53.28", review["P"]["evidence_fa"])
        self.assertIn("فسفر تقویتی", review["P"]["action_fa"])
        self.assertIn("860", review["K"]["evidence_fa"])
        self.assertIn("ماده استخراج‌کننده", review["K"]["evidence_fa"])
        self.assertIn("گزارش نشده‌اند", review["N"]["evidence_fa"])
        self.assertIn("کلسیم قابل استخراج ثبت نشده", review["Ca"]["evidence_fa"])
        self.assertIn("گوگرد یا سولفات", review["S"]["evidence_fa"])
        self.assertIn("بور در این گزارش خاک ثبت نشده", review["B"]["evidence_fa"])
        self.assertTrue(all(row["solution_adjustment_mg_l"] is None for row in review.values()))
        self.assertIn("شوری", result["next_steps_fa"][0])
        self.assertIsNone(result["numeric_fertilizer_recommendation"])
        self.assertTrue(result["manual_transfer_only"])
        self.assertFalse(result["hydrobuddy_modified"])
        self.assertFalse(result["field_use_approved"])
        self.assertNotIn("phosphorus_environment",codes)

    def test_ec_boundary(self):
        for v in (0,2,4,8,16,33):
            d=sample()
            d["measurements"]["EC"]["value"]=v
            f=next(x for x in diagnose_manual(d)["findings"] if x["code"]=="salinity")
            self.assertEqual(f["priority"],1 if v>=16 else 2 if v>=4 else 4)

    def test_unknown_ec_method(self):
        d=sample()
        d["measurements"]["EC"]["method"]="unknown"
        codes={f["code"] for f in diagnose_manual(d)["findings"]}
        self.assertIn("ec_method",codes)
        self.assertNotIn("salinity",codes)

    def test_invalid_value(self):
        for value in (-1,float("nan"),True):
            d=sample()
            d["measurements"]["EC"]["value"]=value
            with self.assertRaises(ValueError):
                diagnose_manual(d)

    def test_texture_conflict(self):
        d=sample()
        d["measurements"]["sand"]["value"]=10
        self.assertIn("texture_sum",{x["code"] for x in diagnose_manual(d)["findings"]})

    def test_no_calibration_no_claim(self):
        d=sample()
        del d["profile"]
        codes={f["code"] for f in diagnose_manual(d)["findings"]}
        self.assertIn("unverified_P",codes)
        self.assertNotIn("nutrient_P",codes)

    def test_fao_method_gate(self):
        d=sample()
        d["profile"]="fao_mediterranean_greenhouse"
        d["measurements"]["Fe"]["method"]="dtpa"
        codes={f["code"] for f in diagnose_manual(d)["findings"]}
        self.assertIn("nutrient_Fe",codes)
        self.assertIn("unverified_K",codes)

if __name__=="__main__":
    print(json.dumps(diagnose_manual(sample()),ensure_ascii=False,indent=2))
    unittest.main()
