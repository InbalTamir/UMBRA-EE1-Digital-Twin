"""Read-only USB serial telemetry and explicitly synthetic bench demonstration."""
import json, math, threading, time
from collections import deque
from datetime import datetime, timezone

# Engineering units; positive battery current = charging.
CHANNELS={"pv_voltage_v":(0,100),"pv_current_a":(0,50),
          "battery_voltage_v":(0,100),"battery_current_a":(-100,100),
          "load_voltage_v":(0,100),"load_current_a":(0,100),
          "panel_temp_c":(-50,120),"battery_temp_c":(-50,120),
          "tilt_deg":(-180,180),"irradiance_w_m2":(0,2000)}

def validate(raw):
    if not isinstance(raw,dict): raise ValueError("Expected a JSON object")
    if type(raw.get("seq")) is not int or raw["seq"]<0: raise ValueError("Missing nonnegative integer seq")
    out={"seq":raw["seq"]}
    for k,(lo,hi) in CHANNELS.items():
        v=raw.get(k)
        if v is None: out[k]=None;continue
        if type(v) not in (int,float) or not math.isfinite(v) or not lo<=v<=hi:
            raise ValueError("Invalid "+k)
        out[k]=float(v)
    if all(out[k] is None for k in CHANNELS):raise ValueError("No sensor channels")
    return out

def product(a,b):return None if a is None or b is None else a*b

def derive(sample, rated_w=20., coefficient=-.004):
    d=dict(sample)
    d["pv_w"]=product(d["pv_voltage_v"],d["pv_current_a"])
    d["battery_w"]=product(d["battery_voltage_v"],d["battery_current_a"])
    d["load_w"]=product(d["load_voltage_v"],d["load_current_a"])
    G,T=d["irradiance_w_m2"],d["panel_temp_c"]
    # Coplanar irradiance measurement already includes panel angle.
    d["predicted_pv_w"]=None if G is None or T is None else rated_w*G/1000*max(0,1+coefficient*(T-25))
    d["pv_error_w"]=None if d["pv_w"] is None or d["predicted_pv_w"] is None else d["pv_w"]-d["predicted_pv_w"]
    return d

class Bench:
    def __init__(self):
        self.lock=threading.RLock()
        self.mode="idle"; self.port=None; self.error=None;self.bad=0
        self.history=deque(maxlen=3600); self.stop=None; self.thread=None
        self.angle=0.;self.light=800.;self.load=5.;self.rated_w=20.
        self.start=time.monotonic();self.received=None;self.seq=0;self.last_seq=None
    def ingest(self,raw):
        with self.lock:
            d=validate(raw)
            if self.last_seq is not None and d["seq"]<=self.last_seq: raise ValueError("Repeated/out-of-order sequence; reconnect after device reset")
            self.last_seq=d["seq"]
            d=derive(d,self.rated_w)
            d["timestamp"]=datetime.now(timezone.utc).isoformat()
            d["elapsed_s"]=time.monotonic()-self.start
            d["mode"]=self.mode
            self.history.append(d);self.received=time.monotonic()
    def disconnect(self):
        with self.lock:
            stop,thread=self.stop,self.thread
            if stop:stop.set()
        if thread:thread.join(timeout=3)
        with self.lock:
            if thread and thread.is_alive():raise ValueError("Reader still stopping; retry disconnect")
            self.mode="idle";self.port=None;self.stop=None;self.thread=None
    def reset(self,mode):
        self.disconnect()
        with self.lock:
            self.mode=mode;self.error=None;self.bad=0;self.history.clear()
            self.start=time.monotonic();self.received=None;self.last_seq=None;self.seq=0
    def configure(self,raw):
        with self.lock:
            for k,lo,hi in (("angle",0,90),("light",0,1000),("load",0,20),("rated_w",1,100)):
                if k not in raw:continue
                v=float(raw[k])
                if not math.isfinite(v) or not lo<=v<=hi: raise ValueError("Invalid "+k)
                setattr(self,k,v)
    def demo(self,raw):
        self.reset("demo");self.configure(raw)
        self.stop=threading.Event()
        def loop():
            while not self.stop.is_set():
                with self.lock:
                    G=self.light*max(0,math.cos(math.radians(self.angle)))
                    temp=25+G*.018
                    pv=self.rated_w*G/1000*max(0,1-.004*(temp-25))*.94
                    batt=(pv*.92-self.load)/12.8
                    self.seq+=1
                    self.ingest(dict(seq=self.seq,pv_voltage_v=16.,pv_current_a=pv/16.,
                        battery_voltage_v=12.8,battery_current_a=batt,load_voltage_v=12.8,
                        load_current_a=self.load/12.8,panel_temp_c=temp,battery_temp_c=25.,
                        tilt_deg=self.angle,irradiance_w_m2=G))
                self.stop.wait(1)
        self.thread=threading.Thread(target=loop,daemon=True);self.thread.start()
    def connect(self,raw):
        try:import serial
        except ImportError:raise ValueError("Install optional serial support: py -m pip install pyserial")
        port=str(raw.get("port","")).strip()
        if not port or len(port)>100:raise ValueError("Enter serial port, e.g. COM3")
        self.reset("serial")
        try: device=serial.Serial(port,115200,timeout=1)
        except Exception as e:
            self.mode="idle";raise ValueError("Cannot open serial port: "+str(e))
        self.port=port;self.stop=threading.Event()
        def loop():
            try:
                while not self.stop.is_set():
                    line=device.read_until(b"\n",8192)
                    if not line:continue
                    try:self.ingest(json.loads(line.decode("utf-8")))
                    except (ValueError,TypeError,UnicodeError) as e:
                        with self.lock:self.bad+=1;self.error=str(e)
            except Exception as e:
                with self.lock:self.error=str(e);self.mode="idle"
            finally:device.close()
        self.thread=threading.Thread(target=loop,daemon=True);self.thread.start()
    def status(self):
        with self.lock:
            age=None if self.received is None else time.monotonic()-self.received
            return dict(mode=self.mode,port=self.port,error=self.error,bad_packets=self.bad,
                age_s=age,stale=age is None or age>3,latest=self.history[-1] if self.history else None,
                history=list(self.history)[-180:],rated_w=self.rated_w)

BENCH=Bench()
