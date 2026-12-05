%% Controlled PV thermal sensitivity, preliminary assumptions
clear; clc; close all;
root=fileparts(fileparts(mfilename('fullpath')));
s=jsondecode(fileread(fullfile(root,'scenarios','SCN-02_PDR_Parametric.json')));
addpath(fullfile(root,'models','pv'));
files=["weather_worstcase_5dec26.csv","weather_nominal_20apr26_24h.csv","weather_sunny_01aug26_24h.csv"];
labels=["Worst Case","Nominal","Sunny"];
NOCT=45; U1=6.84; % illustrative, not aircraft or selected-cell data
assert(abs(pv_cell_temperature(800,20,1,NOCT,U1)-NOCT)<1e-10);
assert(pv_cell_temperature(0,30,2,NOCT,U1)==30);
assert(pv_cell_temperature(800,20,5,NOCT,U1)<pv_cell_temperature(800,20,1,NOCT,U1));
dt=s.dt_s; ph=s.phases; edges=[0;cumsum([ph.duration_s]')];
t=(0:dt:edges(end)-dt)';
R=table();
figure('Name','SCN02 PV thermal comparison');
for w=1:3
 W=readtable(fullfile(root,'data','weather',files(w)),'TextType','string');
 local=datetime(string(W.Time_Local),'InputFormat','yyyy-MM-dd HH:mm:ss');
 assert(height(W)==24 && all(hours(diff(local))==1));
 i=find(hour(local)==12,1); assert(~isempty(i));
 q=W.Time_Hours(i)+t/3600; assert(max(q)<=W.Time_Hours(end));
 G=interp1(W.Time_Hours,W.GHI_Wm2,q);
 Ta=interp1(W.Time_Hours,W.Temp_C,q);
 wind=interp1(W.Time_Hours,W.Wind_ms,q);
 T=[25+zeros(size(G)),pv_cell_temperature(G,Ta,ones(size(G)),NOCT,U1),pv_cell_temperature(G,Ta,wind,NOCT,U1)];
 P=pv_power_model(G,s.pv.area_m2,s.pv.efficiency,s.pv.mppt_efficiency,T,s.pv.temperature_coefficient_per_C);
 E=sum(P,1)*dt/3600;
 row=table(labels(w),E(1),E(2),E(3),100*(E(3)/E(1)-1),min(T(:,3)),max(T(:,3)),mean(wind),'VariableNames',{'Weather','Fixed25_Wh','NOCT_Wh','WindProxy_Wh','WindProxyChange_pct','MinCell_C','MaxCell_C','MeanWeatherWind_ms'});
 R=[R;row];
 subplot(3,2,2*w-1); plot(t/60,T); grid on; ylabel('Cell temperature [C]'); title(labels(w)); 
 subplot(3,2,2*w); plot(t/60,P); grid on; ylabel('PV power [W]'); title(labels(w));
 if w==1, legend('Fixed 25 C','NOCT at 1 m/s','Weather wind proxy','Location','best'); end
end
subplot(3,2,5); xlabel('Mission time [min]'); subplot(3,2,6); xlabel('Mission time [min]');
disp(R);
% Compare against the actual historical weather-integration output, not sweep values.
ref=readtable(fullfile(root,'results','SCN02_Weather_Integration.csv'),'TextType','string');
for w=1:3
 old=ref.PV_Wh(ref.Weather==labels(w) & ref.Case=="Mid");
 assert(isscalar(old),'Missing historical reference');
 fprintf('%s fixed-temperature residual: %.12g Wh\n',labels(w),R.Fixed25_Wh(w)-old);
 assert(abs(R.Fixed25_Wh(w)-old)<1e-6,'Fixed-temperature regression failed');
end
fprintf('PASS: thermal sanity tests and fixed-temperature regression.\n');
% Weather wind is not relative airflow over wing. No altitude or attitude correction.
% Keep gamma and reference efficiency unchanged to isolate thermal effects.
