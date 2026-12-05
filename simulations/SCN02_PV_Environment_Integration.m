%% Integrated PV screening with illustrative flight conditions
clear; clc; close all;
root=fileparts(fileparts(mfilename('fullpath')));
s=jsondecode(fileread(fullfile(root,'scenarios','SCN-02_PDR_Parametric.json')));
addpath(fullfile(root,'models','pv'));
files=["weather_worstcase_5dec26.csv","weather_nominal_20apr26_24h.csv","weather_sunny_01aug26_24h.csv"];
labels=["Worst Case","Nominal","Sunny"];
env=struct('lat',32.113,'lon',34.805,'albedo',0.2,'pressure_Pa',101325,'NOCT_C',45,'U1',6.84,'irradianceScale',1);
flight=struct('height_m',0,'groundSpeed_ms',15,'groundTrack_deg',0,'tilt_deg',0,'surfaceAz_deg',180);
dt=s.dt_s; t=(0:dt:sum([s.phases.duration_s])-dt)';
R=table(); figure('Name','Integrated environmental PV sensitivity');
ref=readtable(fullfile(root,'results','SCN02_PV_Thermal_Comparison.csv'),'TextType','string');
for w=1:3
 W=readtable(fullfile(root,'data','weather',files(w)),'TextType','string');
 utc=datetime(W.Time_UTC,'InputFormat',"yyyy-MM-dd'T'HH:mm:ss'Z'",'TimeZone','UTC');
 local=datetime(W.Time_Local,'InputFormat','yyyy-MM-dd HH:mm:ss');
 assert(height(W)==24 && all(hours(diff(utc))==1) && all(hours(diff(local))==1));
 assert(all(isfinite(W.Cloud_Pct)&W.Cloud_Pct>=0&W.Cloud_Pct<=100));
 assert(all(isfinite(W.Wind_ms)&W.Wind_ms>=0));
 assert(all(isfinite(W.Wind_Dir)));
 i=find(hour(local)==12,1); assert(~isempty(i));
 q=W.Time_Hours(i)+t/3600; assert(max(q)<=W.Time_Hours(end));
 G=interp1(W.Time_Hours,W.GHI_Wm2,q); Ta=interp1(W.Time_Hours,W.Temp_C,q);
 % Interpolate wind vectors, not angles across the 360-degree boundary.
 % For thermal regression retain original scalar wind interpolation.
 wind=interp1(W.Time_Hours,W.Wind_ms,q);
 e=interp1(W.Time_Hours,W.Wind_ms.*sind(W.Wind_Dir),q);
 n=interp1(W.Time_Hours,W.Wind_ms.*cosd(W.Wind_Dir),q);
 wd=mod(atan2d(e,n),360); time=utc(i)+seconds(t);
 P0=pv_power_model(G,s.pv.area_m2,s.pv.efficiency,s.pv.mppt_efficiency,25,s.pv.temperature_coefficient_per_C);
 [P1,o1]=pv_environment_power(G,time,Ta,wind,wd,flight,s.pv,env);
 f=flight; f.height_m=500; f.tilt_deg=15;
 [P2,o2]=pv_environment_power(G,time,Ta,wind,wd,f,s.pv,env);
 f.surfaceAz_deg=0;
 [P3,o3]=pv_environment_power(G,time,Ta,wind,wd,f,s.pv,env);
 E=sum([P0 P1 P2 P3],1)*dt/3600;
 old=ref.WindProxy_Wh(ref.Weather==labels(w));
 assert(isscalar(old)&&abs(E(2)-old)<1e-6,'Thermal regression failed');
 assert(all(isfinite([P0;P1;P2;P3]))&&all([P0;P1;P2;P3]>=0));
 % Explicit +/-10% GHI sensitivity, not a confidence interval or altitude law.
 lo=env; lo.irradianceScale=0.9; hi=env; hi.irradianceScale=1.1;
 Pl=pv_environment_power(G,time,Ta,wind,wd,flight,s.pv,lo);
 Ph=pv_environment_power(G,time,Ta,wind,wd,flight,s.pv,hi);
 row=table(labels(w),E(1),E(2),E(3),E(4),sum(Pl)*dt/3600,sum(Ph)*dt/3600,max(o2.Cell_C),strjoin(unique(W.GHI_Source),';'),strjoin(unique(W.Quality_Flag),';'),'VariableNames',{'Weather','Fixed25_Wh','ThermalFlat_Wh','Height500South15_Wh','Height500North15_Wh','GHIminus10_Wh','GHIplus10_Wh','SouthMaxCell_C','Source','Quality'});
 R=[R;row];
 subplot(3,1,w); plot(t/60,[P0 P1 P2 P3]); grid on; ylabel('PV [W]'); title(labels(w));
 if w==1, legend('Fixed 25 C','Thermal flat','500 m south 15 deg','500 m north 15 deg','Location','best'); end
end
xlabel('Mission time [min]'); disp(R);
fprintf('PASS: combined environmental model and thermal regression.\n');
% Illustrative constant height/tilt, not a mission trajectory.
% Relative airspeed diagnostic only; thermal model uses scalar weather wind.
% No calibrated altitude irradiance law or flight cooling; source flags retained.
