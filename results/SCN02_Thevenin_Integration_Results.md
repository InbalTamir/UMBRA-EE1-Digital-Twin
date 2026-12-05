# SCN-02 Thevenin integration — 2026-12-05
Code commit e290ab0; evidence: user MATLAB console and figure. Mock 400 Wh nominal / 18.018 Ah, R0 0.05 ohm, R1 0.02 ohm, C1 2000 F, linear OCV 18–25.2 V. 35.5 min mission, noon departure, 0.6 m² PV, fixed 25 C cell temperature.
| Weather | Case | Final SOC % | Min SOC % | Min V | Peak discharge A | Peak C-rate |
|---|---|---:|---:|---:|---:|---:|
| No Solar | Low | 76.570 | 76.570 | 22.543 | 41.699 | 2.3143 |
| No Solar | Mid | 61.626 | 61.626 | 21.703 | 49.429 | 2.7433 |
| No Solar | High | 45.298 | 45.298 | 20.145 | 57.581 | 3.1957 |
| Worst Case | Low | 86.725 | 86.725 | 22.773 | 38.081 | 2.1135 |
| Worst Case | Mid | 72.569 | 72.569 | 22.293 | 45.629 | 2.5324 |
| Worst Case | High | 57.251 | 57.251 | 21.295 | 53.568 | 2.973 |
| Nominal | Low | 94.629 | 94.013 | 22.950 | 35.290 | 1.9586 |
| Nominal | Mid | 81.030 | 80.782 | 22.479 | 42.703 | 2.370 |
| Nominal | High | 66.408 | 66.408 | 21.985 | 50.486 | 2.802 |
| Sunny | Low | 95.306 | 94.634 | 22.965 | 35.050 | 1.9452 |
| Sunny | Mid | 81.752 | 81.445 | 22.495 | 42.451 | 2.356 |
| Sunny | High | 67.186 | 67.186 | 22.002 | 50.220 | 2.7872 |

All 12 provisional screens passed; no missing power solution, unserved and curtailed energy at numerical roundoff, maximum power residual 6.8212e-13 W. This is algebraic power coupling verification, not independent battery energy conservation or measured validation. Charge SOC differs from ideal energy fraction. No actual BMS current, charge, temperature, SOH or voltage limits verified; 18 V is provisional. Peak 57.581 A / 3.1957 C is a modeled demand, not a certified rating. Figure and CSV pending export. Pause for joint progress summary and team interface questions. Minimum required capacity for arbitrary mission duration remains open; 350 Wh is only smallest tested capacity in ideal sweep.
