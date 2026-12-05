function [P,out] = scn02_weather_pv(W,q,pv,mode)
% Shared preliminary PV calculation. q is Time_Hours, not local clock.
% Reference geometry horizontal at weather height until flight profile agreed.
assert(all(diff(W.Time_Hours)>0));
assert(all(q>=W.Time_Hours(1)&q<=W.Time_Hours(end)));
G=interp1(W.Time_Hours,W.GHI_Wm2,q,'linear');
if mode=="legacy"
 P=pv_power_model(G,pv.area_m2,pv.efficiency,pv.mppt_efficiency,pv.cell_temperature_C,pv.temperature_coefficient_per_C);
 out=[]; return
end
assert(mode=="environment");
utc=datetime(string(W.Time_UTC),'InputFormat',"yyyy-MM-dd'T'HH:mm:ss'Z'",'TimeZone','UTC');
assert(all(abs(hours(diff(utc))-diff(W.Time_Hours))<1e-8));
time=utc(1)+hours(q-W.Time_Hours(1));
Ta=interp1(W.Time_Hours,W.Temp_C,q);
wind=interp1(W.Time_Hours,W.Wind_ms,q);
e=interp1(W.Time_Hours,W.Wind_ms.*sind(W.Wind_Dir),q);
n=interp1(W.Time_Hours,W.Wind_ms.*cosd(W.Wind_Dir),q);
wd=mod(atan2d(e,n),360);
flight=struct('height_m',0,'groundSpeed_ms',15,'groundTrack_deg',0,'tilt_deg',0,'surfaceAz_deg',180);
env=struct('lat',32.113,'lon',34.805,'albedo',0.2,'pressure_Pa',101325,'NOCT_C',45,'U1',6.84,'irradianceScale',1);
[P,out]=pv_environment_power(G,time,Ta,wind,wd,flight,pv,env);
% Flight height/attitude and airspeed are illustrative, not approved.
end
