# UMBRA-EE1-Digital-Twin
Mission-Energy Digital Twin for UMBRA-3 | Tel Aviv University EE Capstone Project 3646

## Run the latest GUI — V0.4.1 | 22 Dec 2026

**[מדריך הפעלה קצר (PDF)](docs/UMBRA_EE1_GUI_User_Guide.pdf)** · **[מדריך הפעלה בעברית — GUI Quick Start](docs/GUI_Quick_Start_HE.md)**

This is the current shared dashboard. The main branch is the single entry point; prior versions remain in Git history.

**Windows (no Git required):**
1. [Download the main branch ZIP](https://github.com/InbalTamir/UMBRA-EE1-Digital-Twin/archive/refs/heads/main.zip), extract the entire folder.
2. Install Python 3.10 or newer from [python.org](https://www.python.org/downloads/) if needed.
3. Double-click `START_GUI.bat`. The dashboard opens locally in your browser at http://127.0.0.1:8050. Keep the terminal open; Ctrl+C stops the server.

Alternatively, from the repository root run `py python/gui/app.py` (Windows) or `python3 python/gui/app.py` (macOS/Linux).

- **Mission simulator:** change the scenario and parameters; set PV area to zero for a no-PV run. Optional no-PV overlay, engineering diagnostics and export.
- **Weather:** compare days in April, June, August and December; inspect irradiance, temperature, wind and cloud cover.
- **Electrical results:** voltage, current, detailed battery/energy metrics and CSV export.
- **Aircraft data:** group-provided battery, wing, propulsion and PV nameplate; explicit assumptions and open interface questions.
- **Hardware lab:** synthetic 1 Hz demonstration and read-only serial interface; actual sensors and calibration are still pending.

The initial GUI opens a June demonstration sensitivity (450 Wh, PV 0.90 m², 7.5 kg, 15 m/s, wing-only L/D proxy 31.0, assumed 85% propulsion and 35% PV efficiency). The 400 Wh PDR working case remains selectable; the previous 700 Wh Candidate A remains a separately labeled design sensitivity. See the [dated group input register and rerun results](docs/EE1_Group_Inputs_2026-12-22.md). The prior MATLAB model assumptions and regression evidence were preserved.

No MATLAB, pip packages, or internet connection required for the included SIL and demo. Real USB telemetry optionally requires `py -m pip install pyserial`. See [GUI instructions](python/gui/README.md) and [HIL telemetry protocol](python/gui/HIL_PROTOCOL.md). Results are preliminary, not flight qualification.

## Shared PDR baseline — 2026-12-05
SCN-02 is the short-mission preliminary regression workflow; SCN-01 is the 24-hour mission reference. Results are simulated with mock parameters, not validated flight or hardware limits.

## Repository map
- `python/gui/`: current interactive SIL and HIL dashboard.
- `config/`: baseline workbook.
- `data/weather/`: weather inputs.
- `models/`: reusable PV and battery models and weather acquisition.
- `scenarios/SCN-02_PDR_Parametric.json`: reference mission and assumptions.
- `simulations/`: runnable MATLAB scripts.
- `results/`: CSV, PNG and Markdown evidence.
- `tests/`: model tests.
- `docs/`: engineering documentation.

## MATLAB workflow
From the repository root:
1. `run('simulations/SCN02_Mission_Profile.m')` — no-solar energy baseline.
2. `run('simulations/SCN02_Weather_Integration.m')` — weather integration.
3. `run('simulations/SCN02_Parametric_Sweep.m')` — 324 ideal energy screening combinations.
4. `run('simulations/SCN02_Thevenin_Integration.m')` — dynamic battery screening.

Each script is a separate run. Preserve SCN-01 as a synthetic regression case. Existing result files are historical run evidence; the renamed winter input paths have not yet been rerun after merging.

## Current weather inputs
- `data/weather/weather_worstcase_5dec26.csv` (renamed winter input)
- `data/weather/weather_nominal_20apr26_24h.csv`
- `data/weather/weather_sunny_01aug26_24h.csv`
- `data/weather/weather_june_21jun26_24h.csv` (ERA5 reanalysis snapshot and source JSON; GUI)

Use local timestamps for departure alignment. Archive weather is modeled historical data, not necessarily direct measurements. No need to fetch weather again to run the existing simulations.

## API security
Before running `models/weather/fetch_tomorrow_weather.m`, set the local environment variable `TOMORROW_API_KEY`. Never commit the key. Revoke and replace any previously committed key; removing it from current code does not erase Git history.

## Next work
Develop PV/environment and battery/energy improvements in separate branches from updated main. Preserve existing regression evidence. Coordinate interfaces and integrate after individual tests. Actual component limits, thermal/SOH models, full dynamic energy conservation and hardware validation remain open.

## Environmental PV upgrade — 2026-12-05
The three weather-driven SCN-02 scripts now default to `pvMode="environment"`; select `legacy` to reproduce the original fixed-temperature calculation. Original results remain preserved; updated energy results use the suffix `_Environment`.

New reusable functions in `models/pv/`: `pv_cell_temperature.m` (NOCT-anchored thermal proxy), `pv_effective_irradiance.m` (solar geometry and estimated direct/diffuse plane irradiance), `flight_environment.m` (altitude temperature/density and wind triangle), `pv_environment_power.m` (composition), `scn02_weather_pv.m` (weather adapter).

Independent comparison scripts in `simulations/`: `SCN02_PV_Thermal_Comparison.m`, `SCN02_PV_Irradiance_Comparison.m`, `SCN02_Flight_Environment_Comparison.m`, `SCN02_PV_Environment_Integration.m`. All were run successfully in MATLAB, as were the three updated central energy scripts (12/12, 324/324, 12/12 provisional screens). See [environmental upgrade results](results/SCN02_Environmental_Upgrade_Results.md).

Central simulations use horizontal geometry at weather reference height, with weather wind as thermal proxy. Altitude/attitude sensitivity is tested separately. Actual flight cooling, altitude irradiance, propulsion coupling, component limits and validation remain open. These are simulated results, not flight qualification.

Weather acquisition scripts are grouped in `models/weather/`; generated CSV inputs remain in `data/weather/`. Output paths resolve relative to the repository root.

## SCN-01 24-hour reference screening
The primary digital-twin reference horizon is 24 hours; SCN-02 remains a short-mission regression. See [engineering summary](results/SCN01_24h_Engineering_Summary.md) for evidence, candidate targets and limitations. Run scripts in `simulations/` with prefix `SCN01_24h_` in this order: Weather_Integration, Design_Thresholds, Feasibility_Envelope, Physical_Power_Screen, Coupled_Design, Candidate_Robustness, Candidate_Thevenin, Design_Margins. The 10 Hz evidence was generated by changing dt from 1 to 0.1 s in Candidate_Thevenin for comparison. Results are preliminary simulations; no flight qualification or winter/multi-day closure is claimed.
