%% SCN-01 ideal design thresholds
% Recorded hourly hold; native start times retained. No extrapolation.
clear; clc; close all;
root=fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'models','pv'));
s=jsondecode(fileread(fullfile(root,'scenarios','SCN-02_PDR_Parametric.json')));
files=["weather_worstcase_5dec26.csv","weather_nominal_20apr26_24h.csv","weather_sunny_01aug26_24h.csv"];
labels=["Worst Case","Nominal","Sunny"]; cases=["Low","Mid","High"];
% Exact interval boundaries: weather hours plus mission phase transitions.
dur=[s.phases.duration_s]'; dur(3)=86400-sum(dur([1 2 4 5]));
edges=[0;cumsum(dur)]; b=unique([edges;(0:3600:86400)']);
dt=diff(b)/3600; mid=(b(1:end-1)+b(2:end))/2;
phase=discretize(mid,edges);
prop=zeros(5,3);
for k=1:5, prop(k,:)=reshape(s.phases(k).propulsion_W,1,3); end
aux=s.loads.avionics_W+s.loads.auxiliary_W;
loadW=prop(phase,:)+aux;
area=s.pv.area_m2; reserve=s.battery.reserve_soc_pct/100;
assert(s.battery.initial_soc_pct==100 && reserve>=0 && reserve<1);
R=table(); Q=table();
for w=1:3
 W=readtable(fullfile(root,'data','weather',files(w)),'TextType','string');
 assert(height(W)==24 && all(diff(W.Time_Hours)==1));
 hourly=scn02_weather_pv(W,W.Time_Hours,s.pv,"environment");
 pv=hourly(floor(mid/3600)+1); pv=pv(:);
 epv=sum(pv.*dt); assert(abs(epv-sum(hourly))<1e-8);
 % Maximum cumulative deficit from any earlier peak, exact for ideal full initial battery.
 for c=1:3
  demand=sum(loadW(:,c).*dt);
  net=[0;cumsum((pv-loadW(:,c)).*dt)];
  cap=max(cummax(net)-net)/(1-reserve);
  areaBound=area*demand/epv;
  % At energy-neutral area, maximum circular deficit gives ideal cyclic usable storage.
  netCycle=[0;cumsum((pv*areaBound/area-loadW(:,c)).*dt)];
  cyclicCap=(max(netCycle)-min(netCycle))/(1-reserve);
  R=[R;table(labels(w),cases(c),epv,demand,areaBound,cap,cyclicCap,'VariableNames',{'Weather','Case','PV_Wh','Demand_Wh','EnergyNeutralArea_m2','MinFullStartCapacity_Wh','IdealCyclicCapacityAtNeutralArea_Wh'})];
 end
 for a=[0.55 0.6 0.65]
  % Other phase propulsion and all auxiliary loads fixed; solve daily energy equality for cruise propulsion.
  other=sum((prop(phase,1).*(phase~=3)+aux).*dt);
  cruiseHours=sum(dt(phase==3));
  maxCruise=(epv*a/area-other)/cruiseHours;
  Q=[Q;table(labels(w),a,epv*a/area,maxCruise,'VariableNames',{'Weather','PVArea_m2','PV_Wh','MaxCruisePropulsion_W_LowTransitions'})];
 end
end
disp(R); disp(Q);
assert(max(abs(R.Demand_Wh(1:3)-[3376.66666666667;5775.41666666667;8174.16666666667]))<1e-7);
assert(max(abs(R.PV_Wh([1 4 7])-[372.168650885644;914.449944380043;977.754335094678]))<1e-6);
fprintf('PASS: exact interval integration agrees with prior 1-second simulation.\n');
figure('Name','SCN-01 ideal design thresholds');
subplot(2,1,1); bar(reshape(R.EnergyNeutralArea_m2,3,3)'); hold on; yline(.65,'--'); ylabel('PV area [m^2]'); xticklabels(labels); legend(cases); grid on;
subplot(2,1,2); bar(reshape(R.MinFullStartCapacity_Wh,3,3)'); hold on; yline(450,'--'); ylabel('Battery capacity [Wh]'); xticklabels(labels); legend(cases); grid on;
% Negative cruise power ceiling means even fixed loads exceed daily PV budget.
% Cyclic capacity assumes selectable initial SOC and exactly repeated weather/load.
% No mass coupling, losses, current limits or hardware validation.
