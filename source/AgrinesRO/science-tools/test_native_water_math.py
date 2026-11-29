"""Numerical acceptance of the compiled native HydroBuddy water conversions."""
import unittest
from native_bridge import water_panel, conductivity_evidence, runtime

class NativeWaterConversionTests(unittest.TestCase):
    def test_elemental_ion_units(self):
        runtime()
        panel={"human_confirmed":True,"lab_reference":"synthetic numerical reference",
               "density_kg_l":1.01,"observations":[
                 {"analyte":"NO3","value":62.0049,"unit":"mg/L"},
                 {"analyte":"NH4","value":1,"unit":"mmol/L"},
                 {"analyte":"SO4","value":2,"unit":"meq/L"},
                 {"analyte":"PO4","value":94.9714,"unit":"mg/L"},
                 {"analyte":"K","value":1000,"unit":"ug/L"},
                 {"analyte":"Ca","value":100,"unit":"ppm"},
                 {"analyte":"Mg","value":1000,"unit":"µmol/L"}]}
        actual,_=water_panel(panel)
        for key,val in {"NO3_N":14.0067,"NH4_N":14.0067,"S":32.065,"P":30.9738,"K":1,"Ca":101,"Mg":24.305}.items():
            self.assertAlmostEqual(actual[key],val,places=8)
    def test_conductivity_and_ambiguous_equivalent(self):
        panel={"human_confirmed":True,"lab_reference":"fixture","temperature_c":35,
               "observations":[{"analyte":"EC","value":600,"unit":"µS/cm","temperature_basis":"raw",
                 "linear_coefficient_pct_per_c":2,"coefficient_reference":"synthetic test coefficient"}]}
        self.assertAlmostEqual(conductivity_evidence(panel)["ec_25c_ds_m"],.5)
        panel["observations"]=[{"analyte":"PO4","value":1,"unit":"meq/L"}]
        with self.assertRaisesRegex(ValueError,"Ambiguous equivalent basis"):
            water_panel(panel)

    def test_well_ro_mass_balance(self):
        from native_bridge import prepare_water_mix
        mix={"sources":[{"id":"well","fraction":.35},{"id":"ro","fraction":.65}]}
        def panel(ca,no3):
            return {"human_confirmed":True,"lab_reference":"numerical fixture","observations":[
              {"analyte":"Ca","value":ca,"unit":"mg/L"},
              {"analyte":"NO3","value":no3,"unit":"mmol/L"}]}
        result,_,evidence=prepare_water_mix(mix,{"well":panel(120,2),"ro":panel(4,0)})
        self.assertAlmostEqual(result["Ca"],44.6)
        self.assertAlmostEqual(result["NO3_N"],9.80469)
        self.assertEqual(result,evidence["native_water_input_mg_l"])
        self.assertTrue(evidence["requires_missing_confirmation"])
        mix["sources"][0]["fraction"]=.2
        with self.assertRaises(ValueError):
            prepare_water_mix(mix,{"well":panel(120,2),"ro":panel(4,0)})
