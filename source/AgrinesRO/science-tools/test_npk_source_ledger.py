"""Regression tests for source ledger using the compiled native executable; selected fixtures mock only DBF data."""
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

    def test_native_ledger_totals_all_elements_and_signed_differences(self):
        from npk_review import ledger_totals
        water={name:{k:(j+1)*(i+1)*.125 for i,k in enumerate(ELEMENTS)}
               for j,name in enumerate(("well","ro"))}
        parts={name:{k:(j+1)*(i+1)*.25 for i,k in enumerate(ELEMENTS)}
               for j,name in enumerate(("a","b","c"))}
        expected={k:sum(v[k] for v in water.values())+sum(v[k] for v in parts.values()) for k in ELEMENTS}
        targets={k:{"value_mg_l":expected[k]+(-1,0,1)[i%3]} for i,k in enumerate(ELEMENTS) if i%4!=0}
        modeled={k:expected[k]+(-.06,0,.04)[i%3] for i,k in enumerate(ELEMENTS)}
        result=ledger_totals(water,parts,targets,modeled)
        self.assertEqual(set(result),set(ELEMENTS))
        for k in ELEMENTS:
            r=result[k]
            self.assertAlmostEqual(r["water"],sum(v[k] for v in water.values()),places=10)
            self.assertAlmostEqual(r["fertilizer"],sum(v[k] for v in parts.values()),places=10)
            self.assertAlmostEqual(r["total"],expected[k],places=10)
            if k in targets:
                goal=targets[k]["value_mg_l"]
                self.assertAlmostEqual(r["deviation"],expected[k]-goal,places=10)
                self.assertAlmostEqual(r["water_excess"],max(0,r["water"]-goal),places=10)
            else:
                self.assertIsNone(r["deviation"])
                self.assertIsNone(r["water_excess"])
            self.assertAlmostEqual(r["native_difference"],expected[k]-modeled[k],places=10)
            self.assertEqual(r["within_tolerance"],abs(expected[k]-modeled[k])<=.05)
        print("Native ledger totals parity: 16 elements, 2 water sources, 3 fertilizers",flush=True)

    def test_native_ledger_zero_excess_and_no_fallback(self):
        from npk_review import ledger_totals
        from native_bridge import native_math
        zero=ledger_totals({}, {}, {"Ca":{"value_mg_l":80}})
        self.assertEqual(zero["Ca"]["total"],0)
        self.assertEqual(zero["Ca"]["deviation"],-80)
        self.assertIsNone(zero["Ca"]["native_difference"])
        water={"well":{k:95 if k=="Ca" else 0 for k in ELEMENTS}}
        excess=ledger_totals(water,{},{"Ca":{"value_mg_l":80}})
        self.assertEqual(excess["Ca"]["water_excess"],15)
        self.assertEqual(excess["Ca"]["deviation"],15)
        with self.assertRaises(ValueError):
            native_math([["LEDGER_TOTAL","Ca",80,"-",1,0,-1]])
        with self.assertRaises(ValueError):
            native_math([["LEDGER_TOTAL","Ca",80,"-",2,0,1]])
        with patch("npk_review.native_math",side_effect=RuntimeError("worker unavailable")):
            with self.assertRaises(RuntimeError):
                ledger_totals(water,{},{})

    def test_native_water_parts_all_elements_and_mix_parity(self):
        from copy import deepcopy
        from npk_review import water_parts
        from native_bridge import prepare_water_mix
        for fractions in ((.35,.65,0),(1,0,0),(0,.25,.75)):
            q=deepcopy(self.q)
            sources=("well","ro","third")
            q["formulation"]["water_mix"]={"sources":[{"id":s,"fraction":f} for s,f in zip(sources,fractions)]}
            q["lab_sources"]={}
            for idx,s in enumerate(sources):
                q["lab_sources"][s]={"human_confirmed":True,"lab_reference":"numeric fixture",
                    "observations":[{"analyte":k,"value":(idx+1)*(i+1)*.125,"unit":"mg/L"}
                                    for i,k in enumerate(ELEMENTS)]}
            parts=water_parts(q)
            mixed,_,_=prepare_water_mix(q["formulation"]["water_mix"],q["lab_sources"])
            for idx,s in enumerate(sources):
                self.assertEqual(set(parts[s]),set(ELEMENTS))
                for i,k in enumerate(ELEMENTS):
                    self.assertAlmostEqual(parts[s][k],fractions[idx]*(idx+1)*(i+1)*.125,places=10)
            for k in ELEMENTS:
                self.assertAlmostEqual(sum(parts[s][k] for s in sources),mixed[k],places=10)
        print("Native water ledger parity: 3 sources, 16 elements, 3 fraction scenarios",flush=True)

    def test_native_water_parts_invalid_fractions_and_no_fallback(self):
        from copy import deepcopy
        from npk_review import water_parts
        from native_bridge import native_math
        for fraction in (-.1, .9, 1.1):
            q=deepcopy(self.q)
            q["formulation"]["water_mix"]["sources"][0]["fraction"]=fraction
            with self.assertRaises(ValueError):
                water_parts(q)
        # Exercise the actual Pascal guard independently of the Python input checks.
        with self.assertRaises(ValueError):
            native_math([["WATER_PARTS",1,"well",.9,*([1]*16)]])
        with patch("npk_review.native_math",side_effect=RuntimeError("worker unavailable")):
            with self.assertRaises(RuntimeError):
                water_parts(self.q)

    def test_native_fertilizer_parts_real_dbf(self):
        from npk_review import materials, fertilizer_parts
        bank=materials(STUDIO)
        names=("Potassium Nitrate","Calcium Nitrate (ag grade)","Potassium Monobasic Phosphate","Potassium Sulfate")
        weights=dict(zip(names,(.125,.25,.075,.05)))
        for volume in (1000,2750):
            parts=fertilizer_parts(weights,bank,volume)
            self.assertEqual(set(parts),set(weights))
            for name,weight in weights.items():
                self.assertEqual(set(parts[name]),set(ELEMENTS))
                for k in ELEMENTS:
                    expected=weight*1e6/volume*bank[name]["purity"]*bank[name]["percent"][k]/100
                    self.assertAlmostEqual(parts[name][k],expected,places=9)
        print("Native fertilizer ledger parity: 4 real DBF salts, 16 elements, 2 volumes",flush=True)

    def test_native_fertilizer_parts_purity_and_zero(self):
        from npk_review import fertilizer_parts
        bank={"salt":{"liquid":False,"purity":.8,"percent":{k:25 if k=="Ca" else 5 if k=="Mg" else 0 for k in ELEMENTS}}}
        self.assertEqual(fertilizer_parts({"salt":.5},bank,1000)["salt"]["Ca"],100)
        self.assertEqual(fertilizer_parts({"salt":.5},bank,1000)["salt"]["Mg"],20)
        self.assertTrue(all(v==0 for v in fertilizer_parts({"salt":0},bank,1000)["salt"].values()))
        with self.assertRaises(ValueError):
            fertilizer_parts({"salt":-.5},bank,1000)
        bank["salt"]["purity"]=0
        with self.assertRaises(ValueError):
            fertilizer_parts({"salt":.5},bank,1000)
        bank["salt"]["purity"]=.8
        with patch("npk_review.native_math",side_effect=RuntimeError("worker unavailable")):
            with self.assertRaises(RuntimeError):
                fertilizer_parts({"salt":.5},bank,1000)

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
    def test_native_stock_delivery_ab_eight_and_zero_rate(self):
        from npk_review import stock_delivery
        for channels in ("AB","ABCDEFGH"):
            for volume in (1000,2750):
                tanks={t:{"finished_stock_l":30+i,"injection_l_per_m3_final":i,
                          "weights_kg":{"Potassium Nitrate":.125*(i+1),
                                        "Calcium Nitrate (ag grade)":.25}}
                       for i,t in enumerate(channels)}
                delivered,reports,total=stock_delivery(tanks,volume)
                for t,row in tanks.items():
                    injected=row["injection_l_per_m3_final"]*volume/1000
                    self.assertAlmostEqual(reports[t]["injected_l"],injected,places=10)
                    for name,kg in row["weights_kg"].items():
                        self.assertAlmostEqual(reports[t]["delivered_weights_kg"][name],
                            kg*(injected/row["finished_stock_l"]),places=10)
                self.assertAlmostEqual(total,sum(r["injected_l"] for r in reports.values()),places=10)
                for name in delivered:
                    self.assertAlmostEqual(delivered[name],sum(r["delivered_weights_kg"][name] for r in reports.values()),places=10)
        print("Native stock delivery parity: AB and eight tanks, 2 volumes, repeated materials, zero rate",flush=True)

    def test_native_stock_delivery_invalid_inputs_and_no_fallback(self):
        from npk_review import stock_delivery
        from native_bridge import native_math
        def tank(l,rate):
            return {"finished_stock_l":l,"injection_l_per_m3_final":rate,"weights_kg":{"salt":.5}}
        for stocks,volume in (({"A":tank(0,1)},1000),({"A":tank(10,11)},1000),
                              ({"A":tank(600,600),"B":tank(600,600)},1000),
                              ({"A":tank(10,-1)},1000),({"A":tank(10,1)},0)):
            with self.subTest(stocks=stocks,volume=volume):
                with self.assertRaises(ValueError):
                    stock_delivery(stocks,volume)
        with self.assertRaises(ValueError):
            native_math([["STOCK_DELIVERY",1000,1,"A",10,1,2,"salt",.5]])
        with patch("npk_review.native_math",side_effect=RuntimeError("worker unavailable")):
            with self.assertRaises(RuntimeError):
                stock_delivery({"A":tank(10,1)},1000)

    def test_direct_weight_and_volume(self):
        with patch("npk_review.materials",return_value=self.bank):
            out=independent_delivery(self.q,None,weights_kg={"salt":.5},final_volume_l=2000)
        self.assertEqual(next(r for r in out["source_rows"] if r["element"]=="Ca")["total_mg_l"],80)

class NativeInventoryTests(unittest.TestCase):
    def test_bundle_order_and_cap_against_previous_algorithm(self):
        from itertools import combinations, islice
        from npk_review import inventory_bundles
        for n in (1,2,3,5,12,25):
            ids=["salt"+str(i) for i in range(n)]
            for stock in (dict.fromkeys(ids,1),{k:0 if i%3==0 else 1 for i,k in enumerate(ids)},dict.fromkeys(ids,0)):
                active=[k for k in ids if stock[k]>0]
                expected=list(islice(([k for k in active if k not in excluded]
                    for r in range(min(2,len(active)-1)+1)
                    for excluded in combinations(active,r)),12))
                limit,bundles=inventory_bundles(ids,stock)
                self.assertEqual(limit,12)
                self.assertEqual(bundles,expected)
        print("Native inventory bundle parity: 18 scenarios including empty stock and search cap",flush=True)

    def test_native_limits_inventory_and_duplicate_decisions(self):
        from npk_review import inventory_check
        subset=["KNO3","Ca nitrate"]
        stock={"KNO3":1,"Ca nitrate":2}
        bounds={"NO3_N":(5,10),"NH4_N":(0,1)}
        actual={"NO3_N":8,"NH4_N":.5}
        def check(masses, measured=actual, seen=()):
            return inventory_check(subset,masses,stock,bounds,measured,list(seen))
        masses={"KNO3":.5,"Ca nitrate":.75}
        status,key=check(masses)
        self.assertEqual(status,"ACCEPT")
        self.assertEqual(check({"KNO3":.5000001,"Ca nitrate":.75},seen=[key])[0],"DUPLICATE")
        self.assertEqual(check({"KNO3":.500001,"Ca nitrate":.75},seen=[key])[0],"ACCEPT")
        self.assertEqual(check({"KNO3":1.01,"Ca nitrate":.75})[0],"STOCK")
        self.assertEqual(check(masses,{"NO3_N":11,"NH4_N":.5}),("LIMITS",{"NO3_N":{"actual_mg_l":11,"min_mg_l":5,"max_mg_l":10}}))
        self.assertEqual(check(masses,{"NO3_N":5,"NH4_N":1})[0],"ACCEPT")
        self.assertEqual(check({"KNO3":1+5e-10,"Ca nitrate":.75})[0],"ACCEPT")

    def test_native_rounding_parity_and_no_fallback(self):
        from math import nextafter, inf
        from npk_review import inventory_check, inventory_bundles
        values=[0,1e-300,0.0000005,0.0000015,.1234565,1.2345675,8589934591.999999,8589934592.0]
        values += [nextafter(x,d) for x in values[2:7] for d in (0,inf)]
        keys=[]
        for v in values:
            status,key=inventory_check(["salt"],{"salt":v},{"salt":1e12},{},{},[])
            self.assertEqual(status,"ACCEPT")
            for old,oldkey in keys:
                self.assertEqual(key==oldkey,(v>0)==(old>0) and round(v,6)==round(old,6),(v,old))
            keys.append((v,key))
        with patch("npk_review.native_math",side_effect=RuntimeError("worker unavailable")):
            with self.assertRaises(RuntimeError):
                inventory_bundles(["salt"],{"salt":1})
            with self.assertRaises(RuntimeError):
                inventory_check(["salt"],{"salt":.5},{"salt":1},{},{},[])

class NativeRankingTests(unittest.TestCase):
    def test_cost_accuracy_stable_ties_and_limit(self):
        from npk_review import rank_variants
        def candidate(name,a,b,errors):
            return {"name":name,"fertilizer_masses_kg":{"a":a,"b":b},
                    "target_deviation_mg_l":dict(zip(ELEMENTS,errors))}
        prices={"a":2,"b":4}
        candidates=[candidate("first",1,0,[-2,1]),candidate("less accurate",.5,.25,[-4]),
                    candidate("better",0,.5,[-1,0]),candidate("tie",1,0,[1]),
                    candidate("cheaper",.25,0,[99]),candidate("expensive",3,0,[0])]
        oracle=sorted(candidates,key=lambda d:(sum(v*prices[k] for k,v in d["fertilizer_masses_kg"].items()),
                                               sum(abs(v) for v in d["target_deviation_mg_l"].values())))
        for limit in (1,2,3):
            got=rank_variants(candidates,prices,"IRR",limit)
            self.assertEqual([d["name"] for d in got],[d["name"] for d in oracle[:limit]])
            for d in got:
                self.assertEqual(d["fertilizer_cost"],sum(v*prices[k] for k,v in d["fertilizer_masses_kg"].items()))
                self.assertEqual(d["currency"],"IRR")
                self.assertTrue(d["within_supplied_limits"])
        self.assertEqual(rank_variants([],prices,"IRR",3),[])
        print("Native ranking parity: cost priority, signed deviation, stable ties and top 1-3",flush=True)

    def test_native_ranking_many_candidates_and_all_elements(self):
        from random import Random
        from npk_review import rank_variants
        rng=Random(7282); prices={"a":1.25,"b":2.5,"c":0}
        for _ in range(8):
            candidates=[{"index":i,"fertilizer_masses_kg":{k:rng.randrange(100)/16 for k in prices},
                         "target_deviation_mg_l":{k:rng.randrange(-100,101)/16 for k in ELEMENTS}}
                        for i in range(12)]
            oracle=sorted(candidates,key=lambda d:(sum(v*prices[k] for k,v in d["fertilizer_masses_kg"].items()),
                                                   sum(abs(v) for v in d["target_deviation_mg_l"].values())))
            got=rank_variants(candidates,prices,"USD",3)
            self.assertEqual([d["index"] for d in got],[d["index"] for d in oracle[:3]])
            for d in got:
                self.assertEqual(d["fertilizer_cost"],sum(v*prices[k] for k,v in d["fertilizer_masses_kg"].items()))

    def test_native_ranking_validation_and_no_fallback(self):
        from native_bridge import native_math
        from npk_review import rank_variants
        for row in (["INVENTORY_RANK",1,3,1,1,1,2,"nan"],
                    ["INVENTORY_RANK",1,3,1,0,1,-2],
                    ["INVENTORY_RANK",1,3,2,0,1,2],
                    ["INVENTORY_RANK",0,4]):
            with self.assertRaises(ValueError):
                native_math([row])
        with patch("npk_review.native_math",side_effect=RuntimeError("worker unavailable")):
            with self.assertRaises(RuntimeError):
                rank_variants([],{},"IRR",3)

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

    def test_native_combined_screen_and_mass_reconciliation(self):
        from npk_review import tank_screen
        name="Potassium Nitrate"
        tanks={"A":{"water_l":10,"temperature_c":20,"weights_kg":{name:.25}},
               "B":{"water_l":15,"temperature_c":20,"weights_kg":{name:.75}}}
        report=tank_screen({name:1},tanks,STUDIO,working_l=1000)
        self.assertTrue(report["dilution_data_complete"])
        self.assertFalse(report["has_precipitation_risk"])
        self.assertAlmostEqual(report["max_dilution_ratio_known_salts"],1000/(750/316))
        for mass in (.99,1.01):
            with self.assertRaisesRegex(ValueError,"reconcile"):
                tank_screen({name:mass},tanks,STUDIO,working_l=1000)
        empty=tank_screen({name:0},{"A":{"water_l":10,"temperature_c":20,"weights_kg":{name:0}}},STUDIO,1000)
        self.assertIsNone(empty["max_dilution_ratio_known_salts"])
        tanks["B"]["temperature_c"]=21
        unknown=tank_screen({name:1},tanks,STUDIO,1000)
        self.assertFalse(unknown["dilution_data_complete"])
        self.assertAlmostEqual(unknown["max_dilution_ratio_known_salts"],1000/(250/316))
        print("Native tank screening parity: split masses, minimum dilution, unknown limits, zero load",flush=True)

    def test_native_screen_guard_and_no_fallback(self):
        from native_bridge import native_math
        for row in (["SCREEN_TANK",0,1000,0],["SCREEN_TANK",1000,1000,0],
                    ["SCREEN_TANK",10,1000,1,"unknown","-","-"],
                    ["SCREEN_ALL",1,1,1,2,.25,.5,0,1,"-"]):
            with self.assertRaises(ValueError):
                native_math([row])
        with patch("npk_review.native_math",side_effect=RuntimeError("worker unavailable")):
            with self.assertRaises(RuntimeError):
                self.screen({"A":{"water_l":10,"temperature_c":20,"weights_kg":{"Potassium Nitrate":.1}}})

    def test_precombined_calcium_compound_is_not_a_second_source(self):
        report = self.screen({"A": {"water_l": 10, "temperature_c": 20,
                                   "weights_kg": {"Calcium Monobasic Phosphate": .1, "Potassium Sulfate": .1}}})
        self.assertFalse(report["has_precipitation_risk"])
        compound = report["tanks"]["A"]["materials"]["Calcium Monobasic Phosphate"]
        self.assertEqual(compound["limit_g_per_l_water"], 18)


if __name__=="__main__":
    unittest.main()
