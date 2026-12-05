%% Preliminary plane-of-array sensitivity; illustrative orientations only
clear; clc; close all;
root=fileparts(fileparts(mfilename('fullpath')));
s=jsondecode(fileread(fullfile(root,'scenarios','SCN-02_PDR_Parametric.json')));
addpath(fullfile(root,'models','pv'));
files=["weather_worstcase_5dec26.csv","weather_nominal_20apr26_24h.csv","weather_sunny_01aug26_24h.csv"];
labels=["Worst Case","Nominal","Sunny"];
lat=32.113; lon=34.805; albedo=0.2; % approximate campus, mock albedo
dt=s.dt_s; t=(0:dt:sum([s.phases.duration_s])-dt)';
R=table(); figure('Name','SCN02 irradiance comparison');
for w=1:3
 W=readtable(fullfile(root,'data','weather',files(w)),'TextType','string');
 local=datetime(string(W.Time_Local),'InputFormat','yyyy-MM-dd HH:mm:ss');
 utc=datetime(string(W.Time_UTC),'InputFormat',"yyyy-MM-dd'T'HH:mm:ss'Z'",'TimeZone','UTC');
 assert(height(W)==24 && all(hours(diff(utc))==1) && all(hours(diff(local))==1));
 i=find(hour(local)==12,1); assert(~isempty(i));
 q=W.Time_Hours(i)+t/3600; assert(max(q)<=W.Time_Hours(end));
 G=interp1(W.Time_Hours,W.GHI_Wm2,q,'linear');
 time=utc(i)+seconds(t);
 [flat,DNI,DHI,z,az]=pv_effective_irradiance(G,time,lat,lon,0,0,albedo);
 south=pv_effective_irradiance(G,time,lat,lon,15,180,albedo);
 north=pv_effective_irradiance(G,time,lat,lon,15,0,albedo);
 assert(max(abs(flat-G))<1e-8,'Horizontal identity failed');
 assert(max(abs(DHI+DNI.*max(0,cosd(z))-G))<1e-8,'GHI closure failed');
 assert(all(isfinite([flat;south;north])) && all([flat;south;north]>=0));
 assert(pv_effective_irradiance(0,time(1),lat,lon,15,180,albedo)==0);
 P=pv_power_model([flat,south,north],s.pv.area_m2,s.pv.efficiency,s.pv.mppt_efficiency,25,s.pv.temperature_coefficient_per_C);
 E=sum(P,1)*dt/3600;
 row=table(labels(w),z(1),az(1),E(1),E(2),E(3),100*(E(2)/E(1)-1),100*(E(3)/E(1)-1),'VariableNames',{'Weather','StartZenith_deg','StartAzimuth_deg','Flat_Wh','South15_Wh','North15_Wh','SouthChange_pct','NorthChange_pct'});
 R=[R;row];
 subplot(3,1,w); plot(t/60,[flat,south,north]); grid on; ylabel('Irradiance [W/m2]'); title(labels(w));
 if w==1, legend('Horizontal','15 deg south','15 deg north','Location','best'); end
 fprintf('%s | sources: %s | flags: %s\n',labels(w),strjoin(unique(W.GHI_Source),', '),strjoin(unique(W.Quality_Flag),', '));
end
xlabel('Mission time [min]'); disp(R);
ref=readtable(fullfile(root,'results','SCN02_Weather_Integration.csv'),'TextType','string');
for w=1:3
 old=ref.PV_Wh(ref.Weather==labels(w)&ref.Case=="Mid");
 assert(isscalar(old)&&abs(R.Flat_Wh(w)-old)<1e-6,'Flat regression failed');
end
fprintf('PASS: horizontal identity, GHI closure, nonnegative irradiance and historical regression.\n');
% Erbs decomposition is estimated from interpolated hourly GHI; not measured DNI/DHI.
% No altitude, optical incidence loss, aircraft attitude history or thermal correction yet.
