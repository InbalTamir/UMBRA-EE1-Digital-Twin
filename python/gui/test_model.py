import csv
import json
from weather_import import convert
from hil import validate,derive
import unittest
from energy_model import ROOT,compare,simulate,PRESETS,AIRCRAFT_INPUTS
class TestModel(unittest.TestCase):
    def test_matlab_candidate(self):
        path=ROOT/"results"/"SCN01_24h_Candidate_Thevenin.csv"
        with path.open(newline="") as f:
            for expected in csv.DictReader(f):
                p={"weather":{"Nominal":"spring","Sunny":"summer"}[expected["Weather"]],"mode":expected["Mode"].lower()}
                got=simulate(p)["metrics"]
                for py,mat in [("min_soc","MinSOC_pct"),("final_soc","FinalSOC_pct"),("min_voltage","MinVoltage_V"),("max_voltage","MaxVoltage_V"),("peak_current","PeakDischarge_A")]:
                    self.assertAlmostEqual(got[py],float(expected[mat]),places=7)
                self.assertLess(abs(got["residual_wh"]),1e-5)
                self.assertTrue(got["passed"])
    def test_no_pv(self):
        r=compare({"weather":"summer","mode":"stress"})
        self.assertGreater(r["solar"]["metrics"]["min_soc"],r["no_solar"]["metrics"]["min_soc"])
        self.assertEqual(r["no_solar"]["metrics"]["pv_wh"],0)
        self.assertIsNotNone(r["no_solar"]["metrics"]["reserve_time"])
        self.assertFalse(r["no_solar"]["metrics"]["passed"])
        self.assertLess(abs(r["no_solar"]["metrics"]["residual_wh"]),1e-5)
    def test_area_zero(self):
        r=compare({"area":0})
        self.assertAlmostEqual(r["solar"]["metrics"]["min_soc"],r["no_solar"]["metrics"]["min_soc"])
    def test_mass_adjustment(self):
        r=compare({"pv_mass":.5})
        self.assertAlmostEqual(r["no_solar_mass_kg"],7.5)
        self.assertLess(r["no_solar"]["metrics"]["cruise_w"],r["solar"]["metrics"]["cruise_w"])
        self.assertGreater(r["no_solar"]["metrics"]["reserve_time"],compare({})["no_solar"]["metrics"]["reserve_time"])
    def test_june(self):
        with (ROOT/"data/weather/weather_june_21jun26_source.json").open() as f:
            rows=convert(json.load(f)["response"])
        self.assertEqual(len(rows),24)
        self.assertEqual(rows[0]["Time_Local"],"2026-06-21 00:00:00")
        r=compare({"weather":"june"})
        self.assertEqual(r["solar"]["date"],"2026-06-21")
        self.assertGreater(r["solar"]["metrics"]["pv_wh"],0)
        self.assertLess(abs(r["solar"]["metrics"]["residual_wh"]),1e-5)
    def test_hil(self):
        d=derive(validate({"seq":1,"pv_voltage_v":16,"pv_current_a":.5,"irradiance_w_m2":500,"panel_temp_c":25}))
        self.assertEqual(d["pv_w"],8)
        self.assertEqual(d["predicted_pv_w"],10)
        self.assertEqual(d["pv_error_w"],-2)
        self.assertIsNone(d["battery_w"])
        with self.assertRaises(ValueError):validate({"seq":2,"pv_voltage_v":-1})
    def test_group_inputs(self):
        self.assertEqual(PRESETS["pdr"]["capacity"],400)
        self.assertEqual(PRESETS["pdr"]["mass"],7.5)
        self.assertEqual(PRESETS["pdr"]["speed"],15)
        self.assertEqual(PRESETS["pdr"]["ld"],22)
        self.assertEqual(PRESETS["candidate"]["capacity"],700)
        panel=AIRCRAFT_INPUTS["panel"]
        self.assertAlmostEqual(panel["gross_stc_eff_pct"],100/(1000*panel["gross_area_m2"])*100)
        self.assertGreater(panel["width_mm"],AIRCRAFT_INPUTS["wing"]["root_chord_mm"])
        r=compare(dict(PRESETS["pdr"],weather="june"))
        self.assertFalse(r["solar"]["metrics"]["passed"])
        self.assertAlmostEqual(r["solar"]["metrics"]["violation_time"],4.2755555556,places=6)
        self.assertLess(abs(r["solar"]["metrics"]["residual_wh"]),1e-5)
    def test_demo_preset(self):
        p=PRESETS['demo']
        self.assertEqual(p['capacity'],450)
        self.assertEqual(p['weather'],'june')
        self.assertEqual(p['area'],.9)
        for w in ('june','spring','summer'):
            m=simulate(dict(p,weather=w))['metrics']
            self.assertTrue(m['passed'])
            self.assertGreaterEqual(m['min_soc'],20)
            self.assertLess(abs(m['residual_wh']),1e-5)
        self.assertAlmostEqual(simulate(p)['metrics']['min_soc'],26.4678402487,places=6)
    def test_new_pdr_cases(self):
        self.assertEqual(PRESETS["ee2_preferred"]["capacity"],333)
        self.assertEqual(PRESETS["ee2_preferred"]["area"],.625)
        self.assertEqual(PRESETS["ee2_preferred"]["pv_eff"],.242)
        self.assertEqual(PRESETS["ee2_preferred"]["mass"],7.5)
        for key in ("ee2_preferred","ee2_optimistic","me2_limit","ee2_no_pv","baseline_400","pack355","upper450_stress","upper450_reference","ofer09","ee2_winter"):
            p=PRESETS[key]
            m=simulate(p)["metrics"]
            ref=AIRCRAFT_INPUTS["presets"][key]["reference_run"]
            self.assertEqual(m["passed"],ref["passed"],key)
            self.assertAlmostEqual(m["min_soc"],ref["min_soc"],places=6)
            self.assertEqual(m["violation_time"],ref["violation_time"])
            self.assertLess(abs(m["residual_wh"]),1e-5)
        self.assertFalse(simulate(PRESETS["ee2_preferred"])["metrics"]["passed"])
        self.assertTrue(simulate(PRESETS["upper450_reference"])["metrics"]["passed"])
        self.assertFalse(simulate(PRESETS["upper450_stress"])["metrics"]["passed"])
    def test_invalid(self):
        with self.assertRaises(ValueError): simulate({"mass":-1})
if __name__=="__main__": unittest.main()
