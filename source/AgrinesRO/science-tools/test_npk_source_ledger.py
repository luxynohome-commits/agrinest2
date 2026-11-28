"""Regression tests for source ledger; mock DBF data only, no native executable."""
import unittest
from unittest.mock import patch
from npk_review import audit, independent_delivery, tank_screen, ELEMENTS, STUDIO

class SourceLedgerTests(unittest.TestCase):
    def setUp(self):
        self.q = {"formulation":{"volume_l":1000,
            "water_mix":{"sources":[{"id":"well","fraction":1}]},
            "targets":{"Ca":{"value_mg_l":80}}},
            "lab_sources":{"well":{"human_confirmed":True,"lab_reference":"fixture",
                "observations":[{"analyte":"Ca","value":30,"unit":"mg/L"}]}}}
        self.bank = {"salt":{"liquid":False,"purity":1,
                             "percent":{k:20 if k=="Ca" else 0 for k in ELEMENTS}}}
    def ca(self, weights):
        with patch("npk_review.materials", return_value=self.bank):
            out = audit(self.q, weights, None)
        return next(r for r in out["source_rows"] if r["element"]=="Ca")
    def test_sources(self):
        a=self.ca({"salt":.25})
        self.assertEqual((a["water_mg_l"],a["fertilizer_mg_l"],a["total_mg_l"],a["deviation_mg_l"]),(30,50,80,0))
    def test_excess(self):
        self.q["lab_sources"]["well"]["observations"][0]["value"]=95
        a=self.ca({})
        self.assertEqual((a["water_excess_mg_l"],a["deviation_mg_l"]),(15,15))
    def test_missing(self):
        self.q["lab_sources"]["well"]["observations"][0]["analyte"]="K"
        a=self.ca({})
        self.assertIsNone(a["deviation_mg_l"])
        self.assertIsNone(a["water_by_source_mg_l"]["well"])
        self.assertFalse(a["water_data_complete"])
    def test_mix(self):
        self.q["formulation"]["water_mix"]["sources"]=[{"id":"well","fraction":.5},{"id":"ro","fraction":.5}]
        self.q["lab_sources"]["ro"]={"human_confirmed":True,"lab_reference":"fixture",
            "observations":[{"analyte":"Ca","value":10,"unit":"mg/L"}]}
        self.assertEqual(self.ca({})["water_mg_l"],20)
    def test_negative(self):
        with self.assertRaises(ValueError): self.ca({"salt":-1})
    def test_bad_mix(self):
        self.q["formulation"]["water_mix"]["sources"][0]["fraction"]=.8
        with self.assertRaises(ValueError): self.ca({})

class IndependentDeliveryTests(unittest.TestCase):
    setUp = SourceLedgerTests.setUp
    def stock(self, rate=5, finished=10, volume=1000, tanks=None, same=True):
        if tanks is None: tanks={"A":{"finished_stock_l":finished,
            "injection_l_per_m3_final":rate,"weights_kg":{"salt":.5}}}
        with patch("npk_review.materials",return_value=self.bank):
            return independent_delivery(self.q,None,stocks=tanks,final_volume_l=volume,same_water_basis=same)
    def test_half_stock_delivered(self):
        out=self.stock()
        self.assertEqual(out["delivered_weights_kg"],{"salt":.25})
        ca=next(r for r in out["source_rows"] if r["element"]=="Ca")
        self.assertEqual(ca["total_mg_l"],80)
        self.assertEqual(ca["deviation_mg_l"],0)
    def test_stock_overdraw(self):
        with self.assertRaises(ValueError): self.stock(rate=11)
    def test_water_basis(self):
        with self.assertRaises(ValueError): self.stock(same=False)
    def test_eight_independent_channels(self):
        tanks={t:{"finished_stock_l":10,"injection_l_per_m3_final":1,
            "weights_kg":{"salt":.3125}} for t in "ABCDEFGH"}
        out=self.stock(tanks=tanks)
        self.assertEqual(len(out["stocks"]),8)
        self.assertAlmostEqual(out["delivered_weights_kg"]["salt"],.25)
        self.assertEqual(out["injected_total_l"],8)
    def test_direct_weight_and_volume(self):
        with patch("npk_review.materials",return_value=self.bank):
            out=independent_delivery(self.q,None,weights_kg={"salt":.5},final_volume_l=2000)
        self.assertEqual(next(r for r in out["source_rows"] if r["element"]=="Ca")["total_mg_l"],80)

class ConcentrateReferenceTests(unittest.TestCase):
    def screen(self, tanks):
        masses = {name: kg for row in tanks.values() for name, kg in row["weights_kg"].items()}
        return tank_screen(masses, tanks, STUDIO, working_l=1000)

    def test_additive_load_exceeds_limit_when_each_salt_is_below_its_limit(self):
        report = self.screen({
            "A": {"water_l": 10, "temperature_c": 20,
                  "weights_kg": {"Potassium Nitrate": 1, "Potassium Sulfate": 1}},
            "B": {"water_l": 10, "temperature_c": 20,
                  "weights_kg": {"Potassium Monobasic Phosphate": 1}},
        })
        minimum_water = 1000 / 316 + 1000 / 111
        tank = report["tanks"]["A"]
        self.assertEqual(tank["exceeded_materials"], [])
        self.assertAlmostEqual(tank["aggregate_loading_percent"], 100 * minimum_water / 10)
        self.assertEqual(tank["status"], "requires_correction")
        self.assertAlmostEqual(report["max_dilution_ratio_known_salts"], 1000 / minimum_water)

    def test_calcium_phosphate_and_sulfate_are_identified_separately(self):
        calcium = "Calcium Nitrate (ag grade)"
        phosphate = "Potassium Monobasic Phosphate"
        sulfate = "Potassium Sulfate"
        report = self.screen({"A": {"water_l": 10, "temperature_c": 20,
                                   "weights_kg": {calcium: .1, phosphate: .1, sulfate: .1}}})
        self.assertTrue(report["has_precipitation_risk"])
        self.assertFalse(report["dilution_data_complete"])
        self.assertEqual(report["tanks"]["A"]["precipitation_risks"], [
            {"kind": "calcium_phosphate", "calcium_sources": [calcium], "anion_sources": [phosphate]},
            {"kind": "calcium_sulfate", "calcium_sources": [calcium], "anion_sources": [sulfate]},
        ])

    def test_precombined_calcium_compound_is_not_a_second_source(self):
        report = self.screen({"A": {"water_l": 10, "temperature_c": 20,
                                   "weights_kg": {"Calcium Monobasic Phosphate": .1, "Potassium Sulfate": .1}}})
        self.assertFalse(report["has_precipitation_risk"])
        compound = report["tanks"]["A"]["materials"]["Calcium Monobasic Phosphate"]
        self.assertEqual(compound["limit_g_per_l_water"], 18)


if __name__=="__main__":
    unittest.main()
