"""Independent soil extract regression using laboratory report 43993 and boundary fixtures."""
import unittest
from soil_interpreter import diagnose_manual

def report():
    def row(value, unit, method):
        return dict(value=value,unit=unit,method=method)
    r={"EC":row(4.3,"dS/m","saturated_paste_extract_25c"),
       "pH":row(7.4,"pH","saturated_paste_extract"),"SP":row(52,"%","saturated_paste"),
       "TNV":row(7,"%","unknown"),"OC":row(3.25,"%","unknown"),"N_total":row(.33,"%","unknown"),
       "P":row(165,"mg/kg_dry_soil","unknown"),"K":row(1336,"mg/kg_dry_soil","unknown"),
       "gypsum":row(0,"%","unknown"),"sand":row(52,"%","unknown"),"silt":row(28,"%","unknown"),"clay":row(20,"%","unknown")}
    for key,v in {"Fe":14.9,"Zn":23.5,"Mn":131,"Cu":2.0,"B":5.6}.items():
        r[key]=row(v,"mg/kg_dry_soil","unknown")
    for key,v in {"Ca":46,"Mg":21,"Na":31.3,"Cl":30,"CO3":0,"HCO3":7.6,"SO4":58}.items():
        r[key+"_extract"]=row(v,"meq/L","saturated_paste_extract")
    r["SAR"]=row(5.4,"ratio","saturated_paste_extract")
    for key in ("EC","P","K","Zn","B","Ca_extract","SO4_extract"):
        r[key]["lab_status"]="high"
    return {"measurements":r,"sample_depth_cm":[0,30],"sample_metadata":{"lab_number":"43993","sample_name":"سالن شماره یک","sample_date":"1405/05/07","texture_reported":"L"}}

class SoilExtract(unittest.TestCase):
    def test_lab_report(self):
        out=diagnose_manual(report())
        m=out["derived_metrics"]
        self.assertAlmostEqual(m["SAR_calculated"],31.3/(33.5**.5))
        self.assertEqual(m["salt_class"],"saline")
        self.assertAlmostEqual(m["extract_RSC_meq_L"],-59.4)
        self.assertAlmostEqual(m["extract_hardness_mg_L_as_CaCO3"],50.043*67)
        self.assertNotIn("charge_balance_error_percent",m)
        self.assertIsNone(out["numeric_fertilizer_recommendation"])
        self.assertFalse(out["hydrobuddy_modified"])
        self.assertEqual(len(out["measurements"]),25)
    def test_crop_threshold(self):
        d=report();d["crop"]="pepper"
        self.assertEqual(diagnose_manual(d)["derived_metrics"]["crop_ece_threshold_ds_m"],1.5)
    def test_sar_conflict(self):
        d=report();d["measurements"]["SAR"]["value"]=20
        out=diagnose_manual(d)
        self.assertNotIn("salt_class",out["derived_metrics"])
        self.assertIn("sar_conflict",{f["code"] for f in out["findings"]})
    def test_esp_boundary(self):
        d=report();d["measurements"]={"EC":d["measurements"]["EC"],"CEC":dict(value=20,unit="cmolc/kg",method="ammonium_acetate"),"Na_exchangeable":dict(value=3,unit="cmolc/kg",method="ammonium_acetate")}
        self.assertEqual(diagnose_manual(d)["derived_metrics"]["salt_class"],"saline_sodic")
    def test_unknown_method(self):
        d=report()
        for key in ("Ca_extract","Mg_extract","Na_extract","SAR"):
            d["measurements"][key]["method"]="unknown"
        self.assertNotIn("SAR_used",diagnose_manual(d)["derived_metrics"])
    def test_unit_rejected(self):
        d=report();d["measurements"]["Ca_extract"]["unit"]="mg/kg_dry_soil"
        with self.assertRaises(ValueError): diagnose_manual(d)
    def test_negative_rsc(self):
        d=report();d["measurements"]["RSC"]=dict(value=-59.4,unit="meq/L",method="saturated_paste_extract")
        self.assertEqual(diagnose_manual(d)["measurements"]["RSC"]["value"],-59.4)

    def test_all_report_measurements_have_form_fields(self):
        import re
        from pathlib import Path
        source = Path(__file__).with_name("dashboard.py").read_text(encoding="utf-8")
        form = source.split("const properties=", 1)[1].split("const fields=", 1)[0]
        keys = set(re.findall(r'\["([A-Za-z][A-Za-z0-9_]*)","', form))
        self.assertTrue(set(report()["measurements"]) <= keys)
        self.assertIn("Mn_extract", keys)
        self.assertIn("Mn", keys)
        self.assertGreaterEqual(len(keys), 41)

    def test_zero_calcium_magnesium_invalidates_reported_sar(self):
        d = report()
        for key in ("Ca_extract", "Mg_extract"):
            d["measurements"][key]["value"] = 0
        out = diagnose_manual(d)
        self.assertNotIn("SAR_used", out["derived_metrics"])
        self.assertNotIn("salt_class", out["derived_metrics"])
        self.assertIn("sar_undefined", {f["code"] for f in out["findings"]})

    def test_sulfate_review_and_soluble_manganese(self):
        d = report()
        d["measurements"]["Mn_extract"] = dict(value=0.2, unit="mg/L", method="saturated_paste_extract")
        out = diagnose_manual(d)
        review = next(r for r in out["nutrient_review"] if r["element"] == "S")
        self.assertIn("58 meq/L", review["evidence_fa"])
        self.assertIn("mn_extract_review", {f["code"] for f in out["findings"]})
        self.assertEqual(out["measurements"]["Mn"]["unit"], "mg/kg_dry_soil")
        self.assertEqual(out["measurements"]["Mn_extract"]["unit"], "mg/L")

    def test_metals_screening_and_method_gate(self):
        d = report()
        d["measurements"]["Cd_total"] = dict(value=1.5,unit="mg/kg_dry_soil",method="validated_total_soil")
        d["measurements"]["Pb_total"] = dict(value=61,unit="mg/kg_dry_soil",method="validated_total_soil")
        d["measurements"]["Cr_VI"] = dict(value=5,unit="mg/kg_dry_soil",method="unknown")
        out=diagnose_manual(d)
        codes={f["code"] for f in out["findings"]}
        self.assertIn("metal_high_Cd_total",codes)
        self.assertIn("metal_screen_Pb_total",codes)
        self.assertIn("metal_unverified_Cr_VI",codes)
        self.assertNotIn("metal_high_Cr_VI",codes)
        self.assertIsNone(out["numeric_fertilizer_recommendation"])

    def test_every_metal_has_distinct_form_field(self):
        from pathlib import Path
        from soil_interpreter import METALS_BANK
        source=Path(__file__).with_name("dashboard.py").read_text(encoding="utf-8")
        form=source.split("const metalFields=",1)[1].split(";\n",1)[0]
        import json
        self.assertEqual(set(METALS_BANK),{row[0] for row in json.loads(form)})

    def test_real_sample_report_identity_and_high_flags(self):
        out=diagnose_manual(report())
        self.assertEqual(out["sample_metadata"]["lab_number"],"43993")
        self.assertEqual(out["sample_metadata"]["texture_reported"],"L")
        self.assertEqual(out["sample_depth_cm"],[0,30])
        codes={f["code"] for f in out["findings"]}
        self.assertTrue({"lab_high_"+k for k in ("EC","P","K","Zn","B","Ca_extract","SO4_extract")} <= codes)
        self.assertIn("texture_reported",codes)
        self.assertNotIn("nutrient_P",codes)
        self.assertNotIn("metal_high_Cd_total",codes)
        self.assertEqual(out["measurements"]["gypsum"]["value"],0)
        self.assertEqual(out["measurements"]["CO3_extract"]["value"],0)
        self.assertNotIn("Cd_total",out["measurements"])
        print("SAMPLE_43993",out["derived_metrics"],"measurements",len(out["measurements"]))

    def test_action_plan_real_sample(self):
        d=report();d["crop"]="pepper"
        out=diagnose_manual(d)
        plan={x["code"]:x for x in out["farmer_action_plan"]}
        self.assertTrue({"salt_management","sodium_management","ion_Cl_extract","ion_Na_extract","ion_SO4_extract","excess_P","excess_K","excess_B","excess_Zn","manganese_method","loam_management","metals_not_tested"} <= plan.keys())
        self.assertAlmostEqual(out["derived_metrics"]["pepper_relative_yield_screen_percent"],60.8)
        self.assertAlmostEqual(out["derived_metrics"]["Cl_extract_mg_L"],1063.59)
        self.assertIsNone(out["numeric_fertilizer_recommendation"])
        self.assertIn("گچ",plan["sodium_management"]["action_fa"])
    def test_action_plan_unknown_ec_not_calibrated(self):
        d=report();d["measurements"]["EC"]["method"]="unknown"
        out=diagnose_manual(d)
        self.assertNotIn("salt_management",{x["code"] for x in out["farmer_action_plan"]})
        self.assertNotIn("pepper_relative_yield_screen_percent",out["derived_metrics"])
    def test_salt_sensitive_crop_below_general_threshold(self):
        d=report();d["crop"]="pepper";d["measurements"]["EC"]["value"]=2
        self.assertIn("salt_management",{x["code"] for x in diagnose_manual(d)["farmer_action_plan"]})

    def test_farmer_table_preserves_every_measured_value_and_method_gate(self):
        d=report()
        out=diagnose_manual(d)
        table={x["key"]:x for x in out["farmer_measurement_table"]}
        self.assertEqual(set(table),set(d["measurements"]))
        self.assertEqual(table["P"]["value"],165)
        self.assertIsNone(table["P"]["reference_fa"])
        self.assertIn("olsen",table["P"]["conditional_reference_fa"])
        self.assertIn("مازاد",table["P"]["lab_status_fa"])
        self.assertEqual(table["gypsum"]["value"],0)
        d["profile"]="iran_calcareous_olsen"
        d["measurements"]["P"]["method"]="olsen"
        table={x["key"]:x for x in diagnose_manual(d)["farmer_measurement_table"]}
        self.assertEqual(table["P"]["reference_fa"],"26 تا 45")
        self.assertEqual(table["P"]["status_fa"],"بیشتر از مرجع")
