"""SCN-01 interactive 24 h screening: Python port of Candidate_Thevenin.m.

Unvalidated mock pack and mission assumptions. Positive battery current charges.
Hourly weather hold, rotated to local midnight; 1-second dynamics. No flight
qualification, BMS current trip, pack thermal/SOH model, or multi-day claim.
"""
import calendar
import csv
import math
import json
from datetime import datetime
from pathlib import Path
from weather_import import JUNE_FILE, june_path

ROOT = Path(__file__).resolve().parents[2]
WEATHER = {
    "spring": "weather_nominal_20apr26_24h.csv",
    "summer": "weather_sunny_01aug26_24h.csv",
    "winter": "weather_worstcase_5dec26.csv",
    "june": JUNE_FILE.name,
}
DEFAULTS = dict(weather="spring", mode="stress", capacity=700, area=.65,
    pv_eff=.35, mppt=.95, mass=8, speed=14, ld=22, prop_eff=.8,
    aux=5, initial=100, irradiance=1, tilt=0, pv_mass=0,
    takeoff_s=30, climb_s=120, glide_s=120, landing_s=60,
    takeoff_w=900, climb_w=500, glide_w=0, landing_w=100)
AIRCRAFT_INPUTS = json.loads(Path(__file__).with_name("aircraft_inputs.json").read_text(encoding="utf-8"))
PRESETS = {name: dict(DEFAULTS, **info["overrides"]) for name,info in AIRCRAFT_INPUTS["presets"].items()}
RANGES = dict(capacity=(100,1500), area=(0,1.5), pv_eff=(.1,.5),
    mppt=(.5,1), mass=(5,12), speed=(8,25), ld=(8,35),
    prop_eff=(.4,.95), aux=(0,60), initial=(20,100),
    irradiance=(0,1.5), tilt=(0,60), pv_mass=(0,3),
    takeoff_s=(1,3600), climb_s=(1,3600), glide_s=(1,3600), landing_s=(1,3600),
    takeoff_w=(0,1500), climb_w=(0,1500), glide_w=(0,1500), landing_w=(0,1500))
RESERVE=20.0
DT=1
DURATION=86400

def parameters(raw):
    p=DEFAULTS.copy()
    p.update({k:v for k,v in raw.items() if k in DEFAULTS})
    if p["weather"] not in WEATHER or p["mode"] not in ("reference","stress"):
        raise ValueError("Unknown weather or load case")
    for k,(lo,hi) in RANGES.items():
        try: val=float(p[k])
        except (TypeError,ValueError): raise ValueError(f"Invalid {k}")
        if not math.isfinite(val) or not lo <= val <= hi:
            raise ValueError(f"{k} must be between {lo} and {hi}")
        p[k]=val
    if p["mass"]-p["pv_mass"]<5: raise ValueError("No-PV mass must be at least 5 kg within the current model range")
    for k in ("takeoff_s","climb_s","glide_s","landing_s"):
        if p[k]!=int(p[k]): raise ValueError("Phase durations must be whole seconds")
    return p

def weather(p):
    path=june_path() if p["weather"]=="june" else ROOT/"data"/"weather"/WEATHER[p["weather"]]
    if not path.exists(): raise ValueError("June archive is not imported. Use Import June weather in Weather & scenarios.")
    with path.open(newline="", encoding="utf-8-sig") as f:
        rows=list(csv.DictReader(f))
    if len(rows)!=24 or any(float(r["Time_Hours"])!=i for i,r in enumerate(rows)):
        raise ValueError("Expected exactly 24 consecutive hourly samples")
    midnight=next(i for i,r in enumerate(rows) if r["Time_Local"][11:13]=="00")
    return rows[midnight:]+rows[:midnight]

def plane_irradiance(G,utc,tilt):
    # MATLAB pv_effective_irradiance.m; horizontal reference, optional south tilt.
    t=datetime.fromisoformat(utc.replace("Z","+00:00"))
    h=t.hour+t.minute/60+t.second/3600
    d=t.timetuple().tm_yday; n=366 if calendar.isleap(t.year) else 365
    g=2*math.pi/n*(d-1+(h-12)/24)
    eq=229.18*(.000075+.001868*math.cos(g)-.032077*math.sin(g)-.014615*math.cos(2*g)-.040849*math.sin(2*g))
    dec=.006918-.399912*math.cos(g)+.070257*math.sin(g)-.006758*math.cos(2*g)+.000907*math.sin(2*g)-.002697*math.cos(3*g)+.00148*math.sin(3*g)
    H=math.radians((h*60+eq+4*34.805)%1440/4-180)
    lat=math.radians(32.113); tilt=math.radians(tilt)
    north=math.cos(lat)*math.sin(dec)-math.sin(lat)*math.cos(dec)*math.cos(H)
    up=math.sin(lat)*math.sin(dec)+math.cos(lat)*math.cos(dec)*math.cos(H)
    if up>.065:
        I0=1361*(1+.033*math.cos(2*math.pi*d/n))
        kt=min(1,max(0,G/(I0*up)))
        if kt<=.22: f=1-.09*kt
        elif kt<=.8: f=.9511-.1604*kt+4.388*kt**2-16.638*kt**3+12.336*kt**4
        else: f=.165
        dhi=G*min(1,max(0,f)); dni=(G-dhi)/up
    else: dhi=G; dni=0
    cos_aoi=-north*math.sin(tilt)+up*math.cos(tilt)
    return max(0,dni*max(0,cos_aoi)+dhi*(1+math.cos(tilt))/2+.2*G*(1-math.cos(tilt))/2)

def pv_profile(p,rows):
    result=[]
    for r in rows:
        # Scale irradiance before the thermal model; stress factor afterwards,
        # as in Candidate_Thevenin.m (explicit parametric sensitivity).
        G=plane_irradiance(float(r["GHI_Wm2"])*p["irradiance"],r["Time_UTC"],p["tilt"])
        cell=float(r["Temp_C"])+G/(800/(45-20)-6.84+6.84*float(r["Wind_ms"]))
        power=G*p["area"]*p["pv_eff"]*p["mppt"]*max(0,1-.004*(cell-25))
        result.append(power*(.95 if p["mode"]=="stress" else 1))
    return result

def simulate(raw, solar=True):
    p=parameters(raw)
    rows=weather(p)
    pv=pv_profile(p,rows) if solar else [0.0]*24
    durations=[int(p["takeoff_s"]),int(p["climb_s"]),0,int(p["glide_s"]),int(p["landing_s"])]
    durations[2]=DURATION-sum(durations)
    prop=[p["takeoff_w"],p["climb_w"],0,p["glide_w"],p["landing_w"]]
    prop[2]=p["mass"]*9.81*p["speed"]/(p["ld"]*p["prop_eff"])
    load=[w*(1.05 if p["mode"]=="stress" else 1)+p["aux"] for w in prop]
    q=p["capacity"]/21.6*3600
    r0,r1,c1=.05,.02,2000.
    alpha=math.exp(-DT/(r1*c1))
    b=r0+r1*(1-alpha)+7.2*DT/q
    z=p["initial"]/100; z0=z; rc=0.
    chem=lambda x:q*(18*x+7.2*x*x/2)
    curve=[dict(t=0,soc=100*z,voltage=18+7.2*z,current=0,pv=pv[0],load=load[0])]
    min_soc=z*100; min_v=math.inf; max_v=-math.inf; peak=0.; unmet=0.; curtailed=0.
    pv_wh=load_wh=0.; loss0=loss1=correction=0.; n=0
    first_reserve=first_violation=None; failed=False; phase=0; end=durations[0]
    for k in range(DURATION):
        if k>=end:
            phase+=1; end+=durations[phase]
        ps=pv[k//3600]; pl=load[phase]; req=ps-pl
        a=18+7.2*z-alpha*rc; disc=a*a+4*b*req
        if disc<0 or a<=0:
            failed=True
            if first_violation is None: first_violation=k/3600
            break
        i=2*req/(a+math.sqrt(disc))
        i=min((1-z)*q/DT,max(-z*q/DT,i))
        if i>0: i=min(i,max(0,(25.2-a)/b))
        old_z,old_rc=z,rc
        z=min(1,max(0,z+i*DT/q))
        rc=alpha*rc-r1*(1-alpha)*i
        v=18+7.2*z+i*r0-rc
        actual=i*v
        unmet+=max(0,actual-req)*DT
        curtailed+=max(0,req-actual)*DT
        loss0+=i*i*r0*DT
        steady=-r1*i; d=old_rc-steady; tau=r1*c1
        loss1+=(steady**2*DT+2*steady*d*tau*(1-alpha)+d*d*tau/2*(1-alpha**2))/r1
        mean_rc=steady+d*tau*(1-alpha)/DT
        mean_ocv=18+7.2*(old_z+z)/2
        correction+=i*(v-(mean_ocv+i*r0-mean_rc))*DT
        pv_wh+=ps*DT/3600; load_wh+=pl*DT/3600
        min_soc=min(min_soc,100*z); min_v=min(min_v,v); max_v=max(max_v,v); peak=max(peak,-i)
        n=k+1
        if first_reserve is None and z<RESERVE/100-1e-12: first_reserve=n/3600
        if first_violation is None and (z<RESERVE/100-1e-12 or v<18 or v>25.2+1e-8 or max(0,actual-req)>1e-6):
            first_violation=n/3600
        # Preserve phase transitions and first 3 minutes; otherwise 1-minute plot samples.
        if n%60==0 or n<=180 and n%5==0 or n==end or n==DURATION:
            curve.append(dict(t=n/3600,soc=100*z,voltage=v,current=i,pv=ps,load=pl))
    if n and curve[-1]["t"]!=n/3600:
        curve.append(dict(t=n/3600,soc=100*z,voltage=v,current=i,pv=ps,load=pl))
    residual=(chem(z0)+(pv_wh-load_wh)*3600+unmet-curtailed-chem(z)-.5*c1*rc*rc-loss0-loss1-correction)/3600
    passed=not failed and n==DURATION and min_soc>=20 and min_v>=18 and max_v<=25.2+1e-8 and unmet/3600<1e-6
    return dict(trace=curve,metrics=dict(passed=passed, min_soc=min_soc, final_soc=100*z,
        min_voltage=min_v if n else None,max_voltage=max_v if n else None,
        peak_current=peak, peak_c=peak/(p["capacity"]/21.6),
        pv_wh=pv_wh,load_wh=load_wh,curtailed_wh=curtailed/3600,unserved_wh=unmet/3600,
        residual_wh=residual, reserve_time=first_reserve, violation_time=first_violation,
        completed_h=n/3600,no_solution=failed,cruise_w=prop[2]),
        source=WEATHER[p["weather"]], date=rows[0]["Time_Local"][:10],
        source_quality=rows[0]["GHI_Source"])

def weather_point(p,i,r):
    ghi=float(r["GHI_Wm2"])
    air=float(r["Temp_C"])
    wind=float(r["Wind_ms"])
    poa=plane_irradiance(ghi*p["irradiance"],r["Time_UTC"],p["tilt"])
    cell=air+poa/(800/(45-20)-6.84+6.84*wind)
    return dict(t=i,ghi=ghi,temp=air,wind=wind,cloud=float(r["Cloud_Pct"]),
        wind_dir=float(r["Wind_Dir"]),poa=poa,cell_temp=cell)

def compare(raw):
    p=parameters(raw)
    no_pv=dict(p,mass=p["mass"]-p["pv_mass"],pv_mass=0)
    rows=weather(p)
    return dict(parameters=p, solar=simulate(p,True), no_solar=simulate(no_pv,False),
        no_solar_mass_kg=no_pv["mass"],
        weather_trace=[weather_point(p,i,r) for i,r in enumerate(rows)],
        durations_s=[p["takeoff_s"],p["climb_s"],DURATION-sum(p[k] for k in ("takeoff_s","climb_s","glide_s","landing_s")),p["glide_s"],p["landing_s"]])

def compare_seasons(raw):
    results=[]
    for season in WEATHER:
        if season=="june" and not june_path().exists(): continue
        r=compare(dict(raw,weather=season))
        results.append(dict(weather=season,date=r["solar"]["date"],solar=r["solar"]["metrics"],
            no_solar=r["no_solar"]["metrics"]))
    return results
