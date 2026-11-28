import unittest
from soil_interpreter import diagnose_manual
from soil_threshold_engine import BANK,water_thresholds
class ThresholdBankTests(unittest.TestCase):
    def row(self,v,m):return {"value":v,"method":m,"unit":"mg/kg_dry_soil"}
    def find(self,out,id):return next(x for x in out["threshold_results"] if x["rule_id"]==id)
    def test_k_1000_fao(self):
        out=diagnose_manual({"profile":"fao_mediterranean_greenhouse","measurements":{"K":self.row(1000,"acetic_acid")}})
        r=self.find(out,"fao_gh_K");self.assertEqual(r["status"],"high");self.assertEqual(r["applicability"],"reference_applied");self.assertIsNone(r["toxicity_threshold"])
        self.assertTrue(any(i["code"]=="bank_fao_gh_K" for i in out["expert_sections"][3]["items"]))
    def test_k_1000_ammonium(self):
        out=diagnose_manual({"measurements":{"K":self.row(1000,"ammonium_acetate")}})
        self.assertEqual(self.find(out,"osu_k")["status"],"excessive")
        self.assertEqual(self.find(out,"osu_k")["applicability"],"comparison_only")
        self.assertEqual(self.find(out,"icarda_K_ammonium_acetate")["status"],"at_or_above_critical")
    def test_unknown_not_assumed(self):
        out=diagnose_manual({"measurements":{"K":self.row(1000,"unknown")}})
        self.assertTrue(all(r["status"] is None for r in out["threshold_results"]))
    def test_iran_maize(self):
        for k,expected in [(200,"low"),(200.5,"medium"),(364.5,"medium"),(364.6,"high"),(1000,"high")]:
            out=diagnose_manual({"crop":"maize","measurements":{"K":self.row(k,"ammonium_acetate_1n"),"TNV":{"value":24.5,"unit":"%","method":"back_titration"}}})
            r=self.find(out,"iran_maize_ammonium_acetate_1n");self.assertEqual(r["status"],expected);self.assertEqual(r["critical"],290);self.assertEqual(r["applicability"],"reference_applied")
    def test_p_iran_environment(self):
        out=diagnose_manual({"measurements":{"P":self.row(202.67,"olsen"),"TNV":{"value":24.5,"unit":"%","method":"back_titration"}}})
        self.assertEqual(self.find(out,"iran_p_olsen")["status"],"environmental_risk")
    def test_water_irrigation_and_units(self):
        out=water_thresholds({"irrigation":"surface","measurements":{"ECw":{"value":3.1,"unit":"dS/m"},"B":{"value":4,"unit":"mg/L"},"Na":{"value":10,"unit":"meq/L"},"Ca":{"value":4,"unit":"meq/L"},"Mg":{"value":4,"unit":"meq/L"},"Cl":{"value":11,"unit":"meq/L"}}})
        self.assertEqual(out["metrics"]["SAR_calculated"],5)
        self.assertEqual(next(x for x in out["results"] if x["key"]=="B")["status"],"severe")
        self.assertEqual(next(x for x in out["results"] if x["key"]=="ECw_iran_historical")["status"],"brackish")
        with self.assertRaises(ValueError):water_thresholds({"measurements":{"B":{"value":4,"unit":"mg/kg_dry_soil"}}})
    def test_bank_integrity(self):
        ids=set()
        for r in BANK["soil_rules"]:
            self.assertNotIn(r["id"],ids);ids.add(r["id"]);self.assertIn(r["source"],BANK["sources"]);self.assertIsNone(r["toxicity_threshold"]);self.assertIsNone(r["bands"][-1]["max"])
            bounds=[b["max"] for b in r["bands"][:-1]];self.assertEqual(bounds,sorted(bounds))
