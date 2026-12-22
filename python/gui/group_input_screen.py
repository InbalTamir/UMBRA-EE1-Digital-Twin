"""Reproduce the dated preliminary PDR and historic candidate screens."""
import csv
from energy_model import ROOT, PRESETS, compare
from weather_import import june_path

def main():
    out=ROOT/"results"/"SCN01_24h_Group_Input_Screen_2026-12-22.csv"
    rows=[]
    for name,preset in PRESETS.items():
        for day in ("spring","june","summer","winter"):
            if day=="june" and not june_path().exists():
                continue
            for capacity in ((350,400,450) if name=="pdr" else (700,)):
                r=compare(dict(preset,weather=day,capacity=capacity))
                for key in ("solar","no_solar"):
                    a=r[key]["metrics"]
                    rows.append(dict(preset=name,weather=day,date=r[key]["date"],case=key,
                        capacity_wh=capacity,mass_kg=r["parameters"]["mass"],speed_m_s=r["parameters"]["speed"],
                        aircraft_ld_assumed=r["parameters"]["ld"],pv_area_m2=r["parameters"]["area"] if key=="solar" else 0,
                        pv_eff_assumed=r["parameters"]["pv_eff"],**a))
    with out.open("w",newline="",encoding="utf-8") as f:
        writer=csv.DictWriter(f,fieldnames=rows[0]);writer.writeheader();writer.writerows(rows)
    for r in rows:
        if r["case"]=="solar":
            print(r["preset"],r["weather"],r["capacity_wh"],"min SOC",round(r["min_soc"],2),"hours",r["violation_time"],"pass",r["passed"])
if __name__=="__main__":
    main()
