"""Recompute dated PDR reference cases with the committed June archive.
Does not change the physics model or treat a passing screen as flight approval.
"""
import csv
import json
from pathlib import Path
from energy_model import ROOT, AIRCRAFT_INPUTS, PRESETS, compare
def run():
    rows=[]
    for key, p in PRESETS.items():
        a=compare(p)
        s=a["solar"]["metrics"]; n=a["no_solar"]["metrics"]
        rows.append(dict(id=key, label=AIRCRAFT_INPUTS["presets"][key]["label"],
                         category=AIRCRAFT_INPUTS["presets"][key]["category"],
                         **a["parameters"], **s, no_pv_reserve_h=n["reserve_time"],
                         no_pv_violation_h=n["violation_time"]))
    return rows
if __name__=="__main__":
    rows=run()
    dest=ROOT/"results/SCN01_PDR_Group_Screen_2026-12-30.csv"
    with dest.open("w",newline="",encoding="utf-8") as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
    print(dest)
