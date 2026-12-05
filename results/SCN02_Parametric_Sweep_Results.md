# SCN-02 parametric sweep — 2026-12-05
Code commit f968cee. Evidence: user-provided MATLAB console and figure.
324 combinations passed ideal energy screen for fixed 35.5-minute mission. Three weather records, four local departure hours, three PV areas, three battery capacities, three propulsion cases.
Maximum tested cruise duration (minutes), Mid propulsion, 0.6 m² PV:
| Weather | Departure | 350 Wh | 400 Wh | 450 Wh |
|---|---:|---:|---:|---:|
| Worst Case | 10 | 85 | 100 | 115 |
| Worst Case | 12 | 85 | 95 | 105 |
| Worst Case | 14 | 65 | 75 | 85 |
| Worst Case | 16 | 60 | 70 | 80 |
| Nominal | 10 | 120 | 145 | 165 |
| Nominal | 12 | 130 | 145 | 160 |
| Nominal | 14 | 95 | 110 | 125 |
| Nominal | 16 | 75 | 85 | 95 |
| Sunny | 10 | 130 | 155 | 175 |
| Sunny | 12 | 135 | 155 | 170 |
| Sunny | 14 | 110 | 125 | 135 |
| Sunny | 16 | 80 | 90 | 100 |

Add 5.5 min for non-cruise phases. Cruise grid 0–180 min, step 5 min. These are maximum passing tested durations, not certified endurance. Fixed cell temperature 25 C, ideal battery, 20% reserve, full initial SOC, horizontal GHI proxy, no mass feedback, current/voltage/thermal constraints or flight validation. Worst Case is a scenario label, not a proven bound. All 324 passes refer to fixed mission, not every endurance trial. Full sweep CSV and figure pending user export. Next: analyze PV area and minimum tested battery capacity from full CSV; integrate Thevenin and peak current constraints before design recommendations.
