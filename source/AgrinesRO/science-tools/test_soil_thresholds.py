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

    def test_fao_table_11_all_elements(self):
        for k,lo,hi,m in [("Ca",1200,5000,"acetic_acid"),("Mg",60,350,"acetic_acid"),("K",120,500,"acetic_acid"),("P",10,40,"olsen"),("Fe",5,150,"dtpa"),("Mn",2,80,"dtpa"),("Zn",.7,2,"dtpa"),("Cu",.5,2,"dtpa"),("B",.3,1.5,"hot_water")]:
            for v,status in [(lo*.9,"low"),(lo,"adequate"),(hi,"adequate"),(hi*1.1,"high")]:
                out=diagnose_manual({"profile":"fao_mediterranean_greenhouse","measurements":{k:self.row(v,m)}})
                self.assertEqual(self.find(out,"fao_gh_"+k)["status"],status)
    def test_fao_texture_and_sodium_ambiguity(self):
        d={"K":self.row(130,"acetic_acid"),"Na":self.row(1000,"acetic_acid")}
        for k,v in (("sand",82),("silt",12),("clay",6)):d[k]={"value":v,"unit":"%","method":"hydrometer"}
        out=diagnose_manual({"profile":"fao_mediterranean_greenhouse","measurements":d})
        self.assertEqual(self.find(out,"fao_gh_K")["status"],"adequate")
        self.assertEqual(self.find(out,"fao_texture_K_sandy")["status"],"high")
        self.assertIsNone(self.find(out,"fao_gh_Na_unresolved")["status"])
    def test_unknown_sodicity_royan(self):
        from test_soil_expert import FIX
        for f in FIX:
            out=diagnose_manual(f);r=out["sodium_report"];self.assertEqual(r["classification"],"unknown");self.assertIsNone(r["gypsum_dose"]);self.assertGreaterEqual(len(r["iran_evidence"]),5)
    def test_sodicity_boundaries(self):
        for ec,sar,expected in [(3.99,12.99,"below_classification_thresholds"),(4,12.99,"saline"),(3.99,13,"sodic"),(4,13,"saline_sodic")]:
            out=diagnose_manual({"measurements":{"EC":{"value":ec,"unit":"dS/m","method":"saturated_paste_extract_25c"},"SAR":{"value":sar,"unit":"ratio","method":"saturated_paste_extract"}}})
            self.assertEqual(out["sodium_report"]["classification"],expected)
            self.assertIsNone(out["sodium_report"]["gypsum_dose"])

    def test_water_rsc_iran_reference(self):
        for hco3,expected in [(4,"rsc_low"),(5.25,"rsc_marginal"),(6.5,"rsc_marginal"),(6.6,"rsc_high")]:
            d={k:{"value":v,"unit":"meq/L"} for k,v in (("Ca",2),("Mg",2),("CO3",0),("HCO3",hco3))}
            out=water_thresholds({"measurements":d});r=next(x for x in out["results"] if x["key"]=="RSC");self.assertEqual(r["status"],expected);self.assertEqual(len(out["iran_lab_comparison"]),3)

    def test_operational_k_unknown_and_matching(self):
        for method,mode in [("unknown","provisional_assumed_method"),("acetic_acid","matched_reference"),("ammonium_acetate","method_matched_screen")]:
            out=diagnose_manual({"profile":"fao_mediterranean_greenhouse","measurements":{"K":self.row(1000,method)}})
            r=out["operational_assessment"][0]
            self.assertEqual(r["mode"],mode)
            if method=="ammonium_acetate":
                self.assertEqual(self.find(out,"nmsu_K")["status"],"excessive")
            else:self.assertEqual(r["status"],"high")
            self.assertTrue(any(x["code"]=="operational_K" for x in out["expert_sections"][3]["items"]))
    def test_yara_samples_never_thresholds(self):
        self.assertEqual(len(BANK["yara_examples"]),2)
        self.assertTrue(all(not x["active"] for x in BANK["yara_examples"]))
        self.assertFalse(any(r["source"].startswith("yara_") for r in BANK["soil_rules"]))
    def test_nmsu_risk_and_ucd(self):
        out=diagnose_manual({"crop":"pepper","measurements":{"Cu":self.row(13,"dtpa"),"K":self.row(1000,"ammonium_acetate")}})
        self.assertEqual(self.find(out,"nmsu_risk_Cu")["status"],"possible_toxicity")
        self.assertEqual(self.find(out,"ucd_solanaceous_k")["status"],"response_unlikely")
        self.assertEqual(len(next(x for x in out["operational_assessment"] if x["key"]=="Cu")["possible_toxicity_screens"]),1)
    def test_osu_corrected_mg(self):
        out=diagnose_manual({"measurements":{"Mg":self.row(250,"ammonium_acetate")}})
        self.assertEqual(self.find(out,"osu_Mg")["status"],"medium")
