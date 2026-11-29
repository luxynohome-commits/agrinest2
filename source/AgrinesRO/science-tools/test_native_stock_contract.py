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


# Frozen pre-migration test oracle only; not imported by the production API.
from native_bridge import dbf, field
def reference_stock_plan(root, tanks, masses, volume):
    """Allocate native masses by load and keep calcium apart from phosphate/sulfate."""
    _, fields, rows = dbf(root / "substances_win.dbf")
    chemistry = {}
    for row in rows:
        name = field(row, fields, "NAME")
        chemistry[name] = (float(field(row, fields, "CA") or 0) > 0,
                           any(float(field(row, fields, key) or 0) > 0 for key in ("P", "S")))
    report = {name: {**tank, "stock_used_l": volume / tank["factor"],
                     "injection_l_per_m3_final": 1000 / tank["factor"],
                     "combined_salt_g_l": 0.0, "fertilizers": []}
              for name, tank in tanks.items()}
    groups = {name: (False, False) for name in tanks}
    active_groups = {chemistry[name] for name, mass in masses.items() if mass} - {(False, False)}
    if len(active_groups) > len(tanks):
        raise ValueError("Automatic assignment requires separate active tanks for calcium, phosphate/sulfate, and materials containing both")
    available = sorted(tanks, key=lambda name: (-report[name]["stock_used_l"], name))
    for name, group in zip(available, sorted(active_groups)):
        groups[name] = group
    for material, mass in sorted(masses.items(), key=lambda item: (-item[1], item[0])):
        if not mass:
            continue
        calcium, anion = chemistry[material]
        eligible = [name for name, (has_ca, has_anion) in groups.items()
                    if (calcium, anion) == (has_ca, has_anion)
                    or not (calcium and has_anion or anion and has_ca)]
        if not eligible:
            raise ValueError("Automatic assignment requires separate active tanks for calcium and phosphate/sulfate")
        grams = mass * 1000
        tank = min(eligible, key=lambda name: (
            report[name]["combined_salt_g_l"] + grams / report[name]["stock_used_l"], name))
        entry = report[tank]
        concentration = grams / entry["stock_used_l"]
        entry["fertilizers"].append({"id": material, "total_g": grams, "stock_g_l": concentration})
        entry["combined_salt_g_l"] += concentration
        has_ca, has_anion = groups[tank]
        groups[tank] = has_ca or calcium, has_anion or anion
    return {"tanks": report, "carrier_water_l": max(0, volume - sum(t["stock_used_l"] for t in report.values())),
            "total_salt_g": sum(masses.values()) * 1000, "assignment_mode": "optimize",
            "basis": "Compatibility screening and load balancing of native masses; solubility unverified"}
