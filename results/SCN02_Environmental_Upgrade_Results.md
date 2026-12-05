# SCN-02 environmental upgrade — 2026-12-05
Evidence: MATLAB runs and CSV/PNG files at ca3ce7e. Preliminary simulated results, not hardware validation.
## Thermal and orientation
NOCT-anchored equilibrium model: NOCT 45 C, U1 6.84 assumed; weather wind proxy, not calibrated flight cooling. STC efficiency 25%, gamma -0.004/K retained as mock.
Noon 35.5 min, 0.6 m2: fixed-temperature PV Wh winter/spring/summer 42.244746/76.603193/79.604013; thermal horizontal 40.822627/72.936195/71.296418 (-3.37/-4.79/-10.44%).
Erbs decomposition and isotropic plane transposition tested at horizontal and +/-15 degree orientations. Horizontal identity and GHI closure passed. Combined 500 m south/north 15 degree cases are illustrative; altitude affects ambient temperature, not irradiance directly. +/-10% GHI is sensitivity only.
## Updated energy simulations
Reference geometry horizontal at weather reference height, weather wind thermal proxy. Weather integration 12/12 ideal screens pass, energy accounting and no-solar regression pass.
Matched all 324 old/new sweep rows by weather, departure, PV area, battery capacity, case. All 324 updated ideal screens pass. Minimum final SOC 39.242799%, minimum reserve margin 67.349798 Wh. Cruise grid 0:5:180 min, not certified endurance.
| Weather | Shorter | Unchanged | Longer | Delta range min |
|---|---:|---:|---:|---|
| Winter | 5 | 102 | 1 | -5 to +5 |
| Spring | 28 | 80 | 0 | -10 to 0 |
| Summer | 56 | 52 | 0 | -20 to 0 |
| Total | 89 | 234 | 1 | -20 to +5 |
Thevenin 12/12 provisional screens pass; no-solar high peak 57.580735 A, 3.195731 C, min voltage 20.144961 V, final SOC 45.297664%. High final SOC winter/spring/summer 56.860796/65.451489/65.021905%. Maximum algebraic power residual 4.55e-13 W; not full dynamic energy conservation.
## Remaining limitations
Actual altitude/attitude trajectory, altitude irradiance law, calibrated flight convection, wind/density propulsion coupling, actual component parameters and BMS limits, thermal inertia, SOH, independent validation. Wind direction and density diagnostics do not currently affect central power results. Cloud effects already embedded in GHI; source/quality labels documented, not statistical uncertainty. OPEN_METEO_MEASURED is a legacy label for historical modeled data, not direct campus measurements. Preserve original CSV/PNG as legacy evidence.
