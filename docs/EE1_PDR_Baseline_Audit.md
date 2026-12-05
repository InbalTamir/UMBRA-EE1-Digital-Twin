# EE-1 PDR baseline audit — 2026-12-05
Status: preliminary / parametric, not approved design.
Sources: UMBRA-3 BL-0.3 v1.3 (2026-11-17), sections 1.2, 2, 3.3–3.4; SCN-01 JSON v0.1; EE1 Mock Interfaces v0.1; ME-1 team message supplied 2026-12-05.
 
| Parameter | SCN-01 / mock | BL-0.3 reference | Action |
|---|---|---|---|
| Active PV area m² | 0.6 | 0.55–0.65 | Sweep range |
| Battery Wh | 400 | 350–450 | Sweep range |
| Bus V | 22.2 nominal | 18–25.2, 6S | Verify cell selection |
| Cruise electrical propulsion W | 55.48 | 100–300 | Preserve SCN-01; new PDR sweep |
| Climb propulsion W | absent | 500–800 | Add phase |
| Takeoff propulsion W | absent | 900–1200; temporary peak ceiling 1500 | Add phase; duration TBD |
| PV efficiency / MPPT | 0.25 / 0.95 | technology and derating open | Mock |
| Avionics / auxiliary W | 35 / 5 | team data pending | Mock |
| Initial SOC / reserve % | 100 / 20 | mission policy TBD | Mock |
| Time step s | 0.1 | agreed resolution pending | Preserve for regression |

ME-1 reports agreement with Ofer to explore Reynolds around 240000 rather than original limit 100000. This is a candidate direction, not frozen geometry or an approved change request. Await chord, speed, polars, power required, mass and effective PV area. Do not scale power or area directly by Reynolds ratio.

BL-0.3 section 1.2: solar-assisted UAV demonstrator, not autonomous 24h HAPS. Keep 24h SIL forecast horizon distinct from actual flight duration.

Workbook audit limitation: local uploaded copy named UMBRA_EE1_Baseline_Final.xlsx has blob SHA a486c8216a1ff360375666c8b015fd4c974e42d0, different from GitHub blob adeebc717865a51ff3fcaa458d68e0870d53eb20. Local copy ASM-001 = 1 m² and ASM-004 = 1000 Wh; these disagree with SCN-01, but current GitHub workbook contents have not been decoded. Verify current workbook before editing. ASM-008 in local copy labels 55.48 W as example for 5 kg, 10 m/s.

Next: inspect current workbook, define explicit illustrative flight phase durations (not approved mission), sweep battery/PV/propulsion with time-resolved reserve and unserved energy. Preserve original regression. Coordinate weather integration with Sivan. No component selection or claims of flight endurance until team inputs and validation.
