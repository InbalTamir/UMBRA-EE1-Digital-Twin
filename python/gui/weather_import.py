"""Import one June day of Open-Meteo reanalysis; never generate substitute data."""
import csv, json, math, os, tempfile
from pathlib import Path
from datetime import datetime, timedelta, timezone
from urllib.parse import urlencode
from urllib.request import urlopen

CACHE=Path(__file__).with_name(".local")
JUNE_LOCAL=CACHE/"weather_june_21jun26_24h.csv"
JUNE_FILE=Path(__file__).resolve().parents[2]/"data"/"weather"/JUNE_LOCAL.name
def june_path():
    return JUNE_LOCAL if JUNE_LOCAL.exists() else JUNE_FILE
FIELDS=["Time_Hours","Time_UTC","Time_Local","GHI_Wm2","Temp_C","Cloud_Pct","Wind_ms","Wind_Dir","GHI_Source","Quality_Flag"]
KEYS=["shortwave_radiation","temperature_2m","cloud_cover","wind_speed_10m","wind_direction_10m"]
URL="https://archive-api.open-meteo.com/v1/archive?"+urlencode(dict(
    latitude=32.113,longitude=34.805,start_date="2026-06-20",end_date="2026-06-22",
    hourly=",".join(KEYS),wind_speed_unit="ms",timezone="GMT",models="era5"))

def convert(payload):
    if payload.get("utc_offset_seconds")!=0: raise ValueError("Expected UTC archive response")
    hourly=payload["hourly"]
    times=[datetime.fromisoformat(t).replace(tzinfo=timezone.utc) for t in hourly["time"]]
    index={t:i for i,t in enumerate(times)}
    start=datetime(2026,6,20,21,tzinfo=timezone.utc)
    rows=[]
    for h in range(24):
        utc=start+timedelta(hours=h)
        i=index[utc]
        # API radiation is a preceding-hour mean. Use the value at interval END.
        values=[hourly[k][index[utc+timedelta(hours=1)] if k==KEYS[0] else i] for k in KEYS]
        if any(v is None or not math.isfinite(float(v)) for v in values):
            raise ValueError("Missing June archive data")
        if values[0]<0 or not 0<=values[2]<=100 or values[3]<0 or not 0<=values[4]<=360:
            raise ValueError("Invalid weather data")
        rows.append(dict(zip(FIELDS,[h,utc.strftime("%Y-%m-%dT%H:%M:%SZ"),
            (utc+timedelta(hours=3)).strftime("%Y-%m-%d %H:%M:%S"),*values,
            "OPEN_METEO_ERA5_REANALYSIS","HOURLY_GHI_INTERVAL_START"])))
    return rows

def import_june():
    with urlopen(URL,timeout=25) as r:
        payload=json.load(r)
    rows=convert(payload)
    CACHE.mkdir(exist_ok=True)
    fd,temp=tempfile.mkstemp(dir=CACHE,suffix=".csv")
    try:
        with os.fdopen(fd,"w",newline="",encoding="utf-8") as f:
            writer=csv.DictWriter(f,fieldnames=FIELDS);writer.writeheader();writer.writerows(rows)
        os.replace(temp,JUNE_LOCAL)
    finally:
        if os.path.exists(temp):os.unlink(temp)
    (CACHE/"june_source.json").write_text(json.dumps({"url":URL,"retrieved_utc":datetime.now(timezone.utc).isoformat(),"response":payload},indent=2),encoding="utf-8")
    return {"available":True,"date":"2026-06-21","samples":len(rows),"source":"Open-Meteo ERA5 reanalysis"}

if __name__=="__main__":
    print(import_june())
