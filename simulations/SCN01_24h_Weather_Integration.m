%% SCN-01: 24-hour environmental energy screening (preliminary)
clear; clc; close all;
root=fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'models','pv'));
s=jsondecode(fileread(fullfile(root,'scenarios','SCN-02_PDR_Parametric.json')));
cfg=jsondecode(fileread(fullfile(root,'scenarios','SCN-01_24h_Weather.json')));
dt=cfg.dt_s; duration=cfg.duration_s;
assert(mod(3600,dt)==0 && duration==86400);
t=(0:dt:duration-dt)';
% Extend cruise only; other phases retained as illustrative SCN-02 inputs.
ph=s.phases; dur=[ph.duration_s]';
assert(numel(dur)==5);
dur(3)=duration-sum(dur([1 2 4 5]));
edges=[0;cumsum(dur)]; phase=discretize(t,edges);
prop=zeros(5,3);
for k=1:5, prop(k,:)=reshape(ph(k).propulsion_W,1,3); end
loadW=prop(phase,:)+s.loads.avionics_W+s.loads.auxiliary_W;
cap=s.battery.nominal_energy_Wh; reserve=cap*s.battery.reserve_soc_pct/100;
E0=cap*s.battery.initial_soc_pct/100;
labels=["No Solar","Worst Case","Nominal","Sunny"];
files=["weather_worstcase_5dec26.csv","weather_nominal_20apr26_24h.csv","weather_sunny_01aug26_24h.csv"];
pvW=zeros(numel(t),4); starts=strings(1,4); starts(1)="Not applicable";
for w=1:3
 W=readtable(fullfile(root,'data','weather',files(w)),'TextType','string');
 assert(height(W)==24 && all(diff(W.Time_Hours)==1));
 assert(all(isfinite(W.GHI_Wm2)&W.GHI_Wm2>=0));
 assert(all(isfinite(W.Temp_C)&isfinite(W.Wind_ms)&W.Wind_ms>=0&isfinite(W.Wind_Dir)));
 % Explicit hourly zero-order hold: each recorded value represents its following hour.
 % No fabricated endpoint, no extrapolation. Different recorded start times.
 hourly=scn02_weather_pv(W,W.Time_Hours,s.pv,"environment");
 pvW(:,w+1)=hourly(floor(t/3600)+1);
 starts(w+1)=string(W.Time_Local(1));
 fprintf('%s starts %s local; hourly hold; source %s\n',labels(w+1),starts(w+1),strjoin(unique(string(W.GHI_Source)),', '));
end
R=table(); socMid=zeros(numel(t)+1,4);
cases=["Low","Mid","High"];
for w=1:4
 for c=1:3
  E=zeros(numel(t)+1,1); E(1)=E0; unserved=0; curtailed=0;
  firstReserve=NaN; firstUnserved=NaN;
  for k=1:numel(t)
   req=E(k)+(pvW(k,w)-loadW(k,c))*dt/3600;
   u=max(0,-req); unserved=unserved+u; curtailed=curtailed+max(0,req-cap);
   E(k+1)=min(cap,max(0,req));
   if isnan(firstReserve)&&E(k+1)<reserve-1e-9, firstReserve=(t(k)+dt)/3600; end
   if isnan(firstUnserved)&&u>1e-10, firstUnserved=t(k)/3600; end
  end
  epv=sum(pvW(:,w))*dt/3600; demand=sum(loadW(:,c))*dt/3600;
  residual=E0+epv+unserved-demand-E(end)-curtailed;
  assert(abs(residual)<1e-5 && all(E>=0&E<=cap),'Energy accounting or bounds failed');
  pass=min(E)>=reserve-1e-9 && unserved<1e-8;
  cycle=pass && E(end)>=E0-1e-8;
  R=[R;table(labels(w),starts(w),cases(c),epv,demand,100*E(end)/cap,100*min(E)/cap,min(E)-reserve,firstReserve,firstUnserved,unserved,curtailed,residual,pass,cycle,'VariableNames',{'Weather','StartLocal','Case','PV_Wh','Demand_Wh','FinalSOC_pct','MinSOC_pct','MinReserveMargin_Wh','FirstReserveCross_h','FirstUnserved_h','Unserved_Wh','Curtailed_Wh','Residual_Wh','PassEnergyScreen','PassCycleScreen'})];
  if c==2, socMid(:,w)=100*E/cap; end
 end
end
assert(height(R)==12 && all(R.PV_Wh(1:3)==0));
disp(R); fprintf('PASS: numerical accounting and bounds. Mission feasibility is reported separately.\n');
figure('Name','SCN-01 24h weather screening');
subplot(3,1,1); plot(t/3600,pvW); grid on; ylabel('PV [W]'); legend(labels);
subplot(3,1,2); plot(t/3600,loadW); grid on; ylabel('Demand [W]'); legend(cases);
subplot(3,1,3); plot([t;duration]/3600,socMid); hold on; yline(s.battery.reserve_soc_pct,'--'); grid on; ylabel('SOC [%]'); xlabel('Elapsed mission time [h]'); legend(labels);
% Ideal battery; post-depletion demand is counterfactual, not actual flight.
% Cycle screen is single-window recovery, not proof of multi-day sustainability.
