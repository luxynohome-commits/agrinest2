import json, unittest
from pathlib import Path
from soil_interpreter import diagnose_manual
from soil_expert_report import texture_class,BANK
FIX=json.loads(Path(__file__).with_name("soil_expert_cases.json").read_text(encoding="utf-8"))
def codes(out):return {i["code"] for s in out["expert_sections"] for i in s["items"]}
class ExpertSoilTests(unittest.TestCase):
    def test_three_real_reports(self):
        for case in FIX:
            out=diagnose_manual(case)
            self.assertEqual([x["number"] for x in out["expert_sections"]],list(range(1,11)))
            self.assertTrue(all(x["items"] for x in out["expert_sections"]))
            self.assertEqual(len(out["measurements"]),14)
            self.assertIsNone(out["numeric_fertilizer_recommendation"])
            self.assertFalse(out["hydrobuddy_modified"])
            self.assertNotIn("expert_crop_salt_screen",out["derived_metrics"])
            self.assertTrue({"organic","nitrogen_reserve","cn","texture","extract_Fe","extract_K","overview"}<=codes(out))
            print("EXPERT_CASE",case["sample_metadata"]["lab_number"],"items",sum(len(s["items"]) for s in out["expert_sections"]),"codes",sorted(codes(out)))
    def test_bahmani(self):
        out=diagnose_manual(FIX[0]);self.assertTrue({"sand_organic","royan_conflict_K","royan_conflict_Zn","royan_conflict_Cu","compost"}<=codes(out))
        self.assertEqual(out["derived_metrics"]["texture_usda"],"loamy_sand")
    def test_farzan(self):
        out=diagnose_manual(FIX[1]);self.assertIn("royan_conflict_Fe",codes(out));self.assertEqual(out["derived_metrics"]["texture_usda"],"sandy_loam")
    def test_salari(self):
        out=diagnose_manual(FIX[2]);self.assertTrue({"ph_lime","p_zn","k_mg","salt_excess","sodicity_unknown","carbonate_label_conflict","acid_gate"}<=codes(out));self.assertNotIn("compost",codes(out))
    def test_crop_models(self):
        for crop,(threshold,slope,name) in BANK["crops"].items():
            case=json.loads(json.dumps(FIX[2]));case["crop"]=crop;out=diagnose_manual(case)
            self.assertAlmostEqual(out["derived_metrics"]["expert_crop_salt_screen"]["relative_yield_percent"],max(0,100-slope*(7.92-threshold)))
    def test_reference_not_automatic(self):
        case=json.loads(json.dumps(FIX[0]));case.pop("lab_reference_profile");self.assertNotIn("royan_conflict_K",codes(diagnose_manual(case)))
    def test_invalid_texture_and_minimal_input(self):
        self.assertIsNone(texture_class(20,20,20))
        out=diagnose_manual({"measurements":{"EC":{"value":2,"unit":"dS/m","method":"unknown"}}})
        self.assertEqual(len(out["expert_sections"]),10);self.assertNotIn("expert_crop_salt_screen",out["derived_metrics"])
