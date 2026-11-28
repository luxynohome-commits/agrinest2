"""Stock request validation; does not execute the native Pascal worker."""
import unittest
from native_bridge import stock_contract

class NativeStockContractTests(unittest.TestCase):
    def setUp(self):
        self.ids=list("abcdefgh")
        self.stock={
            "same_water_basis":True,
            "dilution_factor_by_tank":{t:100+i for i,t in enumerate("ABCDEFGH")},
            "capacity_l_by_tank":{t:20 for t in "ABCDEFGH"},
            "temperature_c_by_tank":{t:20 for t in "ABCDEFGH"},
            "stock_water_reference":{t:"water laboratory report" for t in "ABCDEFGH"},
            "assignment":dict(zip(self.ids,"ABCDEFGH")),
            "assignment_mode":"manual",
        }
    def test_eight_independent_factors(self):
        tanks,assignment=stock_contract(self.stock,self.ids,1000)
        self.assertEqual(list(tanks),list("ABCDEFGH"))
        self.assertEqual(assignment["h"],"H")
        self.assertEqual(tanks["H"]["factor"],107)
    def test_capacity(self):
        self.stock["capacity_l_by_tank"]["C"]=1
        with self.assertRaises(ValueError): stock_contract(self.stock,self.ids,1000)
    def test_missing_assignment(self):
        del self.stock["assignment"]["h"]
        with self.assertRaises(ValueError): stock_contract(self.stock,self.ids,1000)
    def test_overdelivery_volume(self):
        self.stock["dilution_factor_by_tank"]={t:2 for t in "ABCDEFGH"}
        self.stock["capacity_l_by_tank"]={t:1000 for t in "ABCDEFGH"}
        with self.assertRaises(ValueError): stock_contract(self.stock,self.ids,1000)
    def test_invalid_channel(self):
        self.stock["assignment"]["h"]="I"
        with self.assertRaises(ValueError): stock_contract(self.stock,self.ids,1000)
    def test_unconfirmed_water(self):
        self.stock["same_water_basis"]=False
        with self.assertRaises(ValueError): stock_contract(self.stock,self.ids,1000)
    def test_direct_unchanged(self):
        self.assertIsNone(stock_contract(None,self.ids,1000))
    def test_sparse_and_single_tanks(self):
        for channels in ("H","ACF","ACDEGH","ABCDEFG"):
            stock={**self.stock, **{k:{t:self.stock[k][t] for t in channels} for k in ("dilution_factor_by_tank","capacity_l_by_tank","temperature_c_by_tank","stock_water_reference")}}
            stock["assignment"]={x:channels[i%len(channels)] for i,x in enumerate(self.ids)}
            tanks,_=stock_contract(stock,self.ids,1000)
            self.assertEqual(list(tanks),list(channels))

    def test_two_tanks(self):
        for k in ("dilution_factor_by_tank","capacity_l_by_tank","temperature_c_by_tank","stock_water_reference"):
            self.stock[k]={t:self.stock[k][t] for t in "AB"}
        self.stock["assignment"]={x:"AB"[i%2] for i,x in enumerate(self.ids)}
        tanks,_=stock_contract(self.stock,self.ids,1000)
        self.assertEqual(list(tanks),list("AB"))

if __name__=="__main__":
    unittest.main()


class AutomaticStockTests(unittest.TestCase):
    def test_separation_and_mass_balance(self):
        from native_bridge import STUDIO, automatic_stock_plan

        salts = {"Calcium Nitrate (ag grade)": .3, "Potassium Sulfate": .2,
                 "Potassium Nitrate": .1}
        tank = {"factor": 100, "capacity_l": 15, "temperature_c": 20, "water_reference": "test"}
        plan = automatic_stock_plan(STUDIO, {"A": tank, "H": tank}, salts, 1000)
        placement = {salt["id"]: channel for channel, data in plan["tanks"].items()
                     for salt in data["fertilizers"]}
        self.assertNotEqual(placement["Calcium Nitrate (ag grade)"], placement["Potassium Sulfate"])
        self.assertAlmostEqual(plan["total_salt_g"], 600)
        self.assertEqual(plan["carrier_water_l"], 980)
        with self.assertRaisesRegex(ValueError, "separate active tanks"):
            automatic_stock_plan(STUDIO, {"A": tank}, salts, 1000)
