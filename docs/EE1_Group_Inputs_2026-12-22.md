# EE-1 | Group inputs and decisions — 22 December 2026

Source: project-group email excerpts and DOKIO nameplate provided by the team
on 22 December. These are working data, not a new approved aircraft baseline.
Numeric transcription and presets: python/gui/aircraft_inputs.json.

| Received input | Treatment |
| --- | --- |
| Battery 6S, 350–450 Wh, 18–25.2 V and 24/30-cell candidate packs | Already-used provisional voltage limits agree; set a 400 Wh midpoint preset, test 350/400/450 Wh. Do not infer cell capacities or electrical limits. |
| ME-1 tapered SD7037 wing; span 3 m, area 0.9 m², 400/300/200 mm chords, 3° outer dihedral, -2° tip twist, 9.2% relative thickness | Record all geometry. Gross wing area is not PV collection area. Use 7.5 kg / 15 m/s as an illustrative working point, not a final mass or speed. |
| ME-1 wing-only analysis: L/D 31.021, drag 2.372 N, aerodynamic power 35.577 W, AoA 4.012°, maximum bending moment 23.046 N·m | Do NOT use as whole-aircraft L/D or electrical load: excludes fuselage, tail and trim drag. Keep provisional L/D 22 and propulsion efficiency 0.8; cruise electrical propulsion = 62.71 W before stress and auxiliary load. |
| T-Motor AT4120 KV500 family; ~300 g; ESC 80 A continuous / 100 A peak proposed; example 15x8 propeller | Record proposed components, not selected or validated. Require cruise electrical power/efficiency map and flight-phase demands. Static thrust is not cruise power. |
| DOKIO DFSP-100M; 100 W ±3%, 18 V MPP, 5.56 A MPP, 22.5 V open-circuit, 5.81 A short-circuit; 1180×540 mm, 1.1 kg | Nameplate at STC, not measured performance. Gross area 0.6372 m², gross efficiency 15.69%; 540 mm width exceeds 400 mm root chord in the intended spanwise orientation. Confirm intended lab use or reconfigurable part, cell dimensions/weight/thickness/bend radius. The 18 V MPP is below full 6S 25.2 V; charger/conversion compatibility and protections need an approved lab design. Do not substitute this panel automatically into the flight model. |

Presets: PDR working case (400 Wh, mass 7.5 kg, speed 15 m/s); historic
Candidate A (700 Wh, mass 8 kg, speed 14 m/s). Both currently assume
0.65 m² usable PV area, 35% PV efficiency (unverified future technology),
L/D 22, propulsion efficiency 80%, 5 W auxiliary demand, illustrative phase
lengths and loads, mock Thevenin parameters. Stress = −5% PV/+5% propulsion.
The 700 Wh design is outside the received PDR energy range. 20% SOC minimum
is mandatory for the modeled screen. Preserve old results and MATLAB baseline.

## Rerun results

Run `python python/gui/group_input_screen.py` from the repo root.
Output: results/SCN01_24h_Group_Input_Screen_2026-12-22.csv. At fixed 00:00
start and current assumptions, every 350/400/450 Wh PDR case reaches the
first limit before solar production becomes appreciable (3.70/4.28/4.85 h);
all fail the 24 h screen. At 400 Wh in June, 1486.17 Wh available PV versus
1721.28 Wh demand; the same-mass no-PV case also reaches its first limit at
4.28 h. PV reduces later unserved energy in the counterfactual trace but does
not extend uninterrupted flight under these start conditions. Candidate A
passes spring, June and summer, not winter; 28.90% minimum SOC in June.
Do not interpret later recovery after first limit as continuous flight.
These are model runs, not a claim that no possible flight design can succeed.

## Next interface decisions

- ME-1/ME-2: full-aircraft drag and mass budget, usable cell coverage.
- ME-3 IF-08: propulsion map and PV/thermal inputs; phase power/durations.
- EE-2 IF-11/12: energy telemetry and faults; EE-1 returns reserve, power
  limit and mode recommendation. Obtain actual battery/MPPT characteristics
  and BMS limits with owners.
- EE-4 IF-14/17: flight state, sensors, time-aligned logs and data dictionary;
  confirm auxiliary loads with owners.
- Hardware: lab equipment specification calls for a low-voltage, limited-
  current bench and prefers Nucleo-H743ZI2 or Teensy 4.1 for HIL; ESP32/STM32
  logger is listed for DAQ. Flight controller is outside EE-1 development
  scope. Confirm chosen lab panel/load/supply, calibrated voltage/current/
  temperature/irradiance/tilt channels, protections and available lab gear.
  1 Hz display/SOC simulation is not confirmation of the equipment document's
  10 Hz energy channels, 100 Hz transient capture or physical acceptance.
- Save measured data and independent comparison; a synthetic demo is not HIL
  acceptance. Validate measurement-to-model update and the required accuracy.

Source for project interfaces/equipment targets: project documents
01_EE1 reference/interfaces v1.0 and 05_EE-1 equipment requirements.
