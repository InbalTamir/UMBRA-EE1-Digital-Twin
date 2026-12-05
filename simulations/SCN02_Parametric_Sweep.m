%% SCN-02 preliminary parametric sizing sweep
clear; clc; close all;
root=fileparts(fileparts(mfilename('fullpath')));
s=jsondecode(fileread(fullfile(root,'scenarios','SCN-02_PDR_Parametric.json')));
addpath(fullfile(root,'models','pv'));
files=["weather_tlv_worstcase_51226_24h.csv","weather_nominal_20apr26_24h.csv","weather_sunny_01aug26_24h.csv"];
labels=["Worst Case","Nominal","Sunny"];
cases=["Low","Mid","High"];
caps=[350 400 450]; areas=[0.55 0.60 0.65]; starts=[10 12 14 16];
ph=s.phases; dur=[ph.duration_s]';
P=zeros(numel(ph),3);
for k=1:numel(ph), P(k,:)=reshape(ph(k).propulsion_W,1,3); end
P=P+s.loads.avionics_W+s.loads.auxiliary_W;
% One-second midpoint integration for screening; phase durations are integer seconds.
dt=1; edges=[0;cumsum(dur)]; t=(0.5:dt:edges(end)-0.5)';
loadW=P(discretize(t,edges),:);
R=table();
for w=1:3
 W=readtable(fullfile(root,'data','weather',files(w)),'TextType','string');
 local=datetime(string(W.Time_Local),'InputFormat','yyyy-MM-dd HH:mm:ss');
 assert(height(W)==24 && all(hours(diff(local))==1));
 assert(all(isfinite(W.GHI_Wm2)&W.GHI_Wm2>=0));
 for h=starts
  idx=find(hour(local)==h,1); assert(~isempty(idx));
  q=W.Time_Hours(idx)+t/3600;
  assert(max(q)<=W.Time_Hours(end));
  G=interp1(W.Time_Hours,W.GHI_Wm2,q,'linear');
  for A=areas
   pv=pv_power_model(G,A,s.pv.efficiency,s.pv.mppt_efficiency,s.pv.cell_temperature_C,s.pv.temperature_coefficient_per_C);
   for B=caps
    for c=1:3
     [soc,margin,unserved,curtailed]=balance(pv,loadW(:,c),B,s,dt);
     % Endurance scan: discrete cruise durations 0:5:180 min.
     % Preserve all other phases; only accept durations within weather coverage.
     best=NaN;
     for cruise=0:5:180
      d=dur; d(3)=cruise*60;
      ed=[0;cumsum(d)]; tt=(0.5:dt:ed(end)-0.5)';
      qq=W.Time_Hours(idx)+tt/3600;
      if max(qq)>W.Time_Hours(end), break; end
      % Repeated edges for zero cruise are avoided by explicit phase expansion.
      ll=repelem(P(:,c),d);
      gg=interp1(W.Time_Hours,W.GHI_Wm2,qq,'linear');
      pp=pv_power_model(gg,A,s.pv.efficiency,s.pv.mppt_efficiency,s.pv.cell_temperature_C,s.pv.temperature_coefficient_per_C);
      [~,m,u,~]=balance(pp,ll,B,s,dt);
      if m>=-1e-8 && u<1e-8, best=cruise; end
     end
     row=table(labels(w),h,A,B,cases(c),sum(pv)*dt/3600,sum(loadW(:,c))*dt/3600,soc,margin,unserved,curtailed,margin>=-1e-8 && unserved<1e-8,best,'VariableNames',{'Weather','StartHour','PVArea_m2','Battery_Wh','Case','PV_Wh','Demand_Wh','FinalSOC_pct','MinReserveMargin_Wh','Unserved_Wh','Curtailed_Wh','PassEnergyScreen','MaxTestedCruise_min'});
     R=[R;row];
    end
   end
  end
 end
end
assert(height(R)==324);
disp(R(R.PVArea_m2==0.6 & R.Battery_Wh==400 & R.Case=="Mid",:));
fprintf('PASS: %d combinations, %d pass ideal energy screen.\n',height(R),sum(R.PassEnergyScreen));
figure('Name','SCN-02 parametric sweep');
for w=1:3
 subplot(1,3,w); hold on;
 for B=caps
  z=R(R.Weather==labels(w)&R.PVArea_m2==0.6&R.Battery_Wh==B&R.Case=="Mid",:);
  plot(z.StartHour,z.MaxTestedCruise_min,'-o','DisplayName',sprintf('%d Wh',B));
 end
 grid on; title(labels(w)); xlabel('Local departure hour'); ylabel('Max tested cruise [min]'); legend('Location','best');
end
% MaxTestedCruise is a grid result capped at 180 min, not a true endurance bound.
% Ideal battery, fixed cell temperature, horizontal GHI, no current/voltage constraints.
function [soc,margin,u,c]=balance(pv,load,B,s,dt)
 e0=B*s.battery.initial_soc_pct/100; e=e0; emin=e; u=0; c=0;
 de=(pv(:)-load(:))*dt/3600;
 for j=1:numel(de)
  q=e+de(j); u=u+max(0,-q); c=c+max(0,q-B);
  e=min(B,max(0,q)); emin=min(emin,e);
 end
 assert(abs(e0+sum(de)+u-c-e)<1e-6,'Energy accounting failure');
 soc=100*e/B; margin=emin-B*s.battery.reserve_soc_pct/100;
end
