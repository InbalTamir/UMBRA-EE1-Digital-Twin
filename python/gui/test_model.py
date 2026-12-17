import csv
import unittest
from energy_model import ROOT,compare,simulate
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
    def test_invalid(self):
        with self.assertRaises(ValueError): simulate({"mass":-1})
if __name__=="__main__": unittest.main()
