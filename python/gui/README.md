# UMBRA EE-1 Energy Digital Twin GUI — V0.5 (2026-12-30)

Download the latest main branch ZIP or clone it. On Windows double-click `START_GUI.bat` in the extracted repository, or start from repository root in Git Bash:

```bash
py python/gui/app.py
```

Use Python 3.10+ (on Linux/macOS use python3). Opens http://127.0.0.1:8050.
No pip packages or MATLAB session needed for SIL or bench demo. Ctrl+C stops.
Use Ctrl+0 in the browser to restore normal zoom. Optional serial support:
`py -m pip install pyserial`.

## Mission simulator

- Independent 24-hour SIL, 1 s Thevenin 1RC update; extrema calculated every step.
- Edit battery capacity, PV area (including 0.85 and 0.90 m²), efficiency,
  aircraft mass, propulsion efficiency, auxiliary demand, speed, L/D, MPPT,
  starting SOC, irradiance scale, panel tilt and phase durations/powers.
- PV system mass defaults to 0 kg: same total mass comparison isolates electrical
  benefit. Enter a measured/estimated PV-system mass to compare a lighter
  no-PV aircraft. Cruise demand is recomputed; transition powers and battery
  capacity remain fixed. This is not a fully redesigned no-PV aircraft.
- Primary view shows the selected configuration only. Set PV area to 0 to remove solar production; optionally overlay a no-PV reference on SOC. Engineering results are on a separate tab; other inputs are available in expandable sections.
- Compare SOC, voltage, power, minimum reserve, time to first violation,
  time to 20% SOC, energy production, demand, unmet and curtailed energy.
  A result of ≥24 h is a censored bound, not an exact flight endurance.
- Export sampled traces, not all 86,400 model steps.
- Startup opens the new EE-2 preferred candidate (333 Wh, nominal 0.625 m²
  cell footprint, 24.2% equivalent PV efficiency). It fails the preliminary
  screen at 3.50 h. All flight loads, whole-aircraft L/D and battery parameters
  remain provisional. 
- The grouped selector distinguishes current group data, baseline alternatives,
  design sensitivity and historical simulations. Aircraft data includes a
  scenario catalog with archived reference runs; select Load to recalculate.
- 0.60 m² is the ME-2 preliminary PV target; 0.90 m² is wing planform and an
  advisor-requested sensitivity, not a confirmed active area. 450 Wh is the
  prior upper baseline alternative, not the preferred 333 Wh pack.
- 85% conversion is a provisional effective conversion proxy, not measured
  MPPT efficiency; the existing temperature and stress factors still apply.
- Historical demo (450 Wh/35% PV) and Candidate A are retained for regression
  and sensitivity, not current design selections. See the dated PDR report.

## Weather & scenarios

Spring 20 Apr, June 21, summer 1 Aug, winter 5 Dec 2026. June snapshot and
raw retrieval metadata are committed in data/weather. Open-Meteo ERA5
reanalysis: requested 32.113 N, 34.805 E, returned grid 32.0 N, 34.75 E.
June local time UTC+3; the API was queried in UTC. GHI is a preceding-hour mean
assigned to the start of the modeled interval. Older profiles are preserved
unchanged and may have different alignment/source conventions. All profiles
are illustrative archive days; near-surface weather does not establish
conditions at flight altitude. Reference and stress cases compare consistently.
June can be refreshed locally (optional, internet access) via GUI or
`py python/gui/weather_import.py`; local cache is ignored by Git. The
committed snapshot works offline and is used unless refreshed.

## Electrical results

Voltage and current graphs, charge/discharge extrema, C-rate, unserved and curtailed energy, residual and SOC reserve time. Export CSV from this tab.

## Aircraft data

Received group input register (30 Dec 2026), separates EE-2 candidate, ME-2 constraints, geometry and wing-only
performance, battery and propulsion candidates, and DOKIO panel nameplate.
Neither the wing L/D nor the received panel is automatically assumed to be
the full aircraft configuration. See docs/EE1_PDR_Review_2026-12-30_HE.md and the previous 22 Dec register.
Reproduce dated PDR reference cases: `py python/gui/pdr_group_screen.py`. The archived results are tied to the committed weather snapshot (no locally refreshed June cache).

## Hardware lab

Working 1 Hz labelled synthetic demo/display (not validation of the 10 Hz energy acquisition / 100 Hz transient acquisition targets in the equipment specification) and optional read-only USB serial
ingestion. Live prediction vs incoming raw PV power, battery/load power,
voltage/current, angle, irradiance and temperatures. Hardware not connected or
validated. Bench vs aircraft parameters stay separate. See HIL_PROTOCOL.md.

## Limits

20% fixed reserve, 18–25.2 V provisional screen; fixed mock R0/R1/C1.
Current trips/BMS/thermal/SOH, true aerodynamics, flight wind demand, EE-2 and
EE-4 maps, high-altitude environment and multi-day validation not implemented.
Phase durations and powers are provisional; demand after depletion is
counterfactual. HIL is not yet physical acceptance or flight qualification.

## Tests

```bash
py python/gui/test_model.py
```

Model regressions against all four saved MATLAB rows, energy closure, bounds,
PV mass accounting, June archived source conversion, bench data validation.
