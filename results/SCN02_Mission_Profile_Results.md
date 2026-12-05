# SCN-02 MATLAB run — 2026-12-05
Code commit: 1572110. User-provided MATLAB console and figure. Status: simulated, preliminary, not calibrated.
Duration: 35.5 min. Zero solar input, ideal 400 Wh battery, 100% initial SOC, 20% reserve, 40 W auxiliary and avionics load.

| Case | Demand Wh | Final SOC % | Minimum reserve margin Wh | Unserved Wh | Energy screen |
|---|---:|---:|---:|---:|---|
| Low | 99.5 | 75.125 | 220.5 | 0 | PASS |
| Mid | 157.42 | 60.646 | 162.58 | 0 | PASS |
| High | 215.33 | 46.167 | 104.67 | 0 | PASS |

Energy accounting PASS. User figure shows expected phase loads and decreasing SOC. Phase durations and landing/glide loads are illustrative assumptions. Peak total load 1240 W in High case; current, terminal voltage, thermal constraints and flight feasibility not validated. Next: battery capacity and PV/irradiance sweeps, then dynamic battery integration. Preserve SCN-01 regression.
