# UMBRA EE-1 Energy Digital Twin GUI — V0.1 (2026-12-17)

**Start from the repository root on Windows Git Bash:**

```bash
python python/gui/app.py
```

The local dashboard opens at http://127.0.0.1:8050 . No pip packages or MATLAB session required (Python 3.10+). Stop using Ctrl+C. For a different port: `python python/gui/app.py --port 8051`.

## What works
- 24-hour interactive SIL, 1 s Thevenin 1RC state update; min/max/peak metrics use every step.
- Candidate A defaults; sliders for battery energy, PV area/efficiency, mass, auxiliary load, propulsion efficiency, plus advanced speed, L/D, MPPT efficiency, initial SOC, irradiance scale and southward tilt.
- Spring, summer and winter archived files from data/weather, rotated to local midnight and hourly-held. June is not available yet.
- Reference and stress, same-mass with/without PV comparison and time to 20% reserve, capped at 24 h. A no-PV case is not a mass-optimized no-PV aircraft. Post-depletion demand is counterfactual.
- Export sampled plot traces. Full one-second steps are used in metrics; plot trace is sampled mostly each minute.
- Python port of `simulations/SCN01_24h_Candidate_Thevenin.m`, the PV environment functions and `battery_thevenin_model.m`. No existing MATLAB scripts or data modified.
- 400 Wh sensitivity preset changes capacity, area, PV efficiency and load only; it is NOT a reproduction of the original baseline mission profile.
- Fixed 20% reserve; 18–25.2 V provisional screen; no hardware/BMS validation. R0/R1/C1 fixed mock parameters. No current trips, battery temperature/SOH, flight convection or real polar, panel mass change or multi-day guarantee. Winter may fail. Do not treat pass as flight clearance.

## Tests
```bash
python python/gui/test_model.py
```
Checks against all four saved spring/summer reference and stress MATLAB candidate rows, energy closure, zero PV, and input validation.

## Next work
Agree the June historical input, import it with source and time zone metadata, add actual EE-2/EE-4 maps and limits, connect serial data ingestion for HIL with timestamps/quality flags, and compare actual vs predicted data on the existing dashboard.
