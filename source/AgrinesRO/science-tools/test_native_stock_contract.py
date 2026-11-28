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
