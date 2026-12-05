%% Preliminary environment sensitivity, not approved flight profile
clear; clc; close all;
root=fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'models','pv'));
assert(abs(flight_environment(25,1000,15,0,0,0,101325)-18.5)<1e-10);
[~,r0,v0]=flight_environment(25,0,15,0,4,0,101325);
[~,r1,v1]=flight_environment(25,1000,15,0,4,180,101325);
assert(r1<r0 && abs(v0-19)<1e-10 && abs(v1-11)<1e-10);
[~,~,vc]=flight_environment(25,0,15,0,4,90,101325);
assert(abs(vc-hypot(15,4))<1e-10);
files=["weather_worstcase_5dec26.csv","weather_nominal_20apr26_24h.csv","weather_sunny_01aug26_24h.csv"];
labels=["Worst Case","Nominal","Sunny"];
H=[0 100 500 1000]; headings=[0 90 180 270];
R=table(); figure('Name','Flight environment sensitivity');
for w=1:3
 W=readtable(fullfile(root,'data','weather',files(w)),'TextType','string');
 local=datetime(W.Time_Local,'InputFormat','yyyy-MM-dd HH:mm:ss');
 i=find(hour(local)==12,1); assert(~isempty(i));
 for h=H
  for hd=headings
   [Ta,rho,Vair]=flight_environment(W.Temp_C(i),h,15,hd,W.Wind_ms(i),W.Wind_Dir(i),101325);
   R=[R;table(labels(w),h,hd,Ta,rho,Vair,W.Wind_ms(i),W.Wind_Dir(i),'VariableNames',{'Weather','Height_m','GroundTrack_deg','Ambient_C','Density_kgm3','Airspeed_ms','WeatherWind_ms','WindFrom_deg'})];
  end
 end
 subplot(1,3,w); z=R(R.Weather==labels(w)&R.Height_m==0,:);
 plot(z.GroundTrack_deg,z.Airspeed_ms,'-o'); grid on; xticks(headings);
 xlabel('Ground track [deg]'); ylabel('Relative airspeed [m/s]'); title(labels(w));
end
disp(R); assert(height(R)==48);
fprintf('PASS: altitude and wind triangle sanity tests; 48 illustrative cases.\n');
% Noon snapshot only. Ground speed 15 m/s, reference pressure 101325 Pa,
% constant lapse rate and unchanged wind with altitude are mock assumptions.
% No irradiance altitude gain, propulsion correction or flight cooling calibration.
