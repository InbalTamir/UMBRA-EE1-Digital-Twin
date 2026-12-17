# UMBRA EE-1 — HIL bench interface v0.2 | 17 Dec 2026

The GUI runs independently in SIL. HIL is a **separate scaled laboratory bench**;
do not wire the aircraft battery to the bench or treat bench data as flight-pack
measurements. The initial software interface is read-only; no flight-controller,
motor, charging or actuator commands are sent.

## Data path

Panel + irradiance sensor + tilt sensor + panel temperature + battery/load
voltage/current sensors → MCU (e.g. ESP32) → USB serial → Python → browser.
The MCU should sample calibrated engineering-unit channels, then emit one
newline-terminated UTF-8 JSON record per second. Faster sampling internally is
possible; 1 Hz telemetry is the initial SOC/energy evaluation target, not a
validated rate for electrical transients. The PC assigns UTC receive time;
a synchronized acquisition clock and calibration ID are future requirements.

## Serial contract

115200 baud, 8N1, one JSON object per line, monotonically increasing integer
`seq`. Reconnect after an MCU reboot. Include only channels actually available;
unknown channels may be null or omitted. At least one sensor is required.
Example **synthetic protocol illustration**, not real sensor output:

```json
{"seq":1,"pv_voltage_v":16.0,"pv_current_a":0.5,"battery_voltage_v":12.8,"battery_current_a":0.2,"load_voltage_v":12.8,"load_current_a":0.3,"panel_temp_c":30.0,"battery_temp_c":25.0,"tilt_deg":15.0,"irradiance_w_m2":500.0}
```

- `pv_voltage_v`, `pv_current_a`: raw PV terminals **before** converter.
- `battery_voltage_v`, `battery_current_a`: battery side; positive current means charging.
- `load_voltage_v`, `load_current_a`: load side; positive current means consumption.
- `panel_temp_c`, `battery_temp_c`: temperatures in degrees Celsius.
- `tilt_deg`: measured angle; convention to be confirmed against fixture.
- `irradiance_w_m2`: irradiance measured in the panel plane using a calibrated sensor.
  Do not apply tilt cosine twice. In demo mode the virtual lamp and wing produce
  synthetic plane irradiance; in serial mode the sensor provides it directly.

The GUI computes power as V × I and a simple raw PV estimate based on user-set
bench nameplate power, measured irradiance, and provisional temperature
coefficient -0.004 / °C. Comparison is in watts, not a claim of calibration.
No estimate is produced if the necessary sensor data are missing. Missing or
stale (>3 s) samples are not represented as fresh measurements. Battery SOC
requires independently established battery capacity, initial SOC and current
calibration; it is intentionally not invented from battery voltage.

## Try without hardware

Open Hardware lab, click Start demo, then adjust tilt, light and load. The
synthetic inputs change at approximately 1 Hz. Compare the telemetry curve
with the bench prediction. Export the latest 180 samples as CSV. Demo is
explicitly labelled; it cannot satisfy the physical HIL acceptance test.

## Connect later

```bash
py -m pip install pyserial
py python/gui/app.py
```

Connect MCU via USB; identify COM port in Windows Device Manager. Close other
serial monitor software; select Hardware lab, enter COM port and Connect.
The reader only receives messages. Sensor electrical wiring, firmware,
protection, power stage and calibration must be finalized before connecting
a powered bench. Neither pyserial nor a physical MCU is needed for SIL/demo.

## Acceptance milestones

1. Verify each channel against a reference instrument; record calibration IDs.
2. Move the panel physically / change illumination; verify the dashboard
   telemetry and the prediction both update, with no stale or mislabeled data.
3. Compare predicted vs measured PV power using a defined error metric,
   repeat tests and record uncertainty.
4. Add calibrated bench SOC estimator, timestamp alignment and agreed
   interface to flight-model recalibration (never directly substitute bench
   battery readings into a full-scale flight model).
