# SCN-02 weather integration — 2026-12-05
Code commit adf3d41. Evidence: user-provided MATLAB console and figure.
35.5 min mission, local departure 12:00, 400 Wh ideal battery, 0.6 m² PV, fixed cell temperature 25 C, initial SOC 100%, reserve 20%.

| Weather | Load case | PV Wh | Demand Wh | Final SOC % | Min reserve margin Wh |
|---|---|---:|---:|---:|---:|
| No Solar | Low | 0 | 99.5 | 75.125 | 220.5 |
| No Solar | Mid | 0 | 157.42 | 60.646 | 162.58 |
| No Solar | High | 0 | 215.33 | 46.167 | 104.67 |
| Worst Case | Low | 42.245 | 99.5 | 85.686 | 262.74 |
| Worst Case | Mid | 42.245 | 157.42 | 71.207 | 204.83 |
| Worst Case | High | 42.245 | 215.33 | 56.728 | 146.91 |
| Nominal | Low | 76.603 | 99.5 | 94.276 | 294.33 |
| Nominal | Mid | 76.603 | 157.42 | 79.797 | 238.08 |
| Nominal | High | 76.603 | 215.33 | 65.317 | 181.27 |
| Sunny | Low | 79.604 | 99.5 | 95.026 | 297.07 |
| Sunny | Mid | 79.604 | 157.42 | 80.547 | 240.82 |
| Sunny | High | 79.604 | 215.33 | 66.068 | 184.27 |

All 12 energy screens PASS; zero unserved and curtailed Wh. Energy accounting and no-solar regression PASS. Weather sources: Dec 5 Tomorrow.io with modeled GHI; Apr 20 and Aug 1 Open-Meteo archive (CSV labels OPEN_METEO_MEASURED do not establish direct measurement). Mid-case solar energy fraction 26.8%, 48.7%, 50.6% respectively. Preliminary simulation, not flight validation. Fixed cell temperature, horizontal GHI proxy, linear hourly interpolation, illustrative phase durations, ideal battery; no altitude, wind, attitude, thermal or current/voltage constraints. Worst Case is a scenario label, not a proven bound. Next: sweep departure time, PV area and capacity; dynamic battery constraints. Figure not yet committed.
