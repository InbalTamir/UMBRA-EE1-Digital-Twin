# UMBRA-EE1-Digital-Twin
Mission-Energy Digital Twin for UMBRA-3 | Tel Aviv University EE Capstone Project 3646

## Shared PDR baseline — 2026-12-05
SCN-02 is the current preliminary mission screening workflow. Results are simulated with mock parameters, not validated flight or hardware limits.

## Repository map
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
