%% Preliminary dynamic battery screening; not component qualification
clear; clc; close all;
root=fileparts(fileparts(mfilename('fullpath')));
s=jsondecode(fileread(fullfile(root,'scenarios','SCN-02_PDR_Parametric.json')));
addpath(fullfile(root,'models','pv'),fullfile(root,'models','battery'));
files=["weather_tlv_worstcase_51226_24h.csv","weather_nominal_20apr26_24h.csv","weather_sunny_01aug26_24h.csv"];
labels=["No Solar","Worst Case","Nominal","Sunny"]; cases=["Low","Mid","High"];
p=struct('capacity_Ah',400/22.2,'R0_ohm',0.05,'R1_ohm',0.02,'C1_F',2000,'OCV_min_V',18,'OCV_max_V',25.2);
% All battery parameters are mock; 18 V is a provisional bus threshold, not BMS certification.
dt=s.dt_s; ph=s.phases; edges=[0;cumsum([ph.duration_s]')];
t=(0:dt:edges(end)-dt)'; P=zeros(numel(ph),3);
for k=1:numel(ph), P(k,:)=reshape(ph(k).propulsion_W,1,3); end
L=P(discretize(t,edges),:)+s.loads.avionics_W+s.loads.auxiliary_W;
G=zeros(numel(t),4);
for w=1:3
 W=readtable(fullfile(root,'data','weather',files(w)),'TextType','string');
 local=datetime(string(W.Time_Local),'InputFormat','yyyy-MM-dd HH:mm:ss');
 i=find(hour(local)==12,1); assert(~isempty(i));
 q=W.Time_Hours(i)+t/3600; assert(max(q)<=W.Time_Hours(end));
 G(:,w+1)=interp1(W.Time_Hours,W.GHI_Wm2,q,'linear');
end
PV=pv_power_model(G,s.pv.area_m2,s.pv.efficiency,s.pv.mppt_efficiency,s.pv.cell_temperature_C,s.pv.temperature_coefficient_per_C);
R=table(); traces=cell(4,3);
alpha=exp(-dt/(p.R1_ohm*p.C1_F));
for w=1:4
 for c=1:3
  soc=s.battery.initial_soc_pct/100; rc=0;
  X=nan(numel(t),3); unmet=0; curtailed=0; infeasible=false; maxerr=0;
  for k=1:numel(t)
   req=PV(k,w)-L(k,c); % positive charging
   a=p.OCV_min_V+(p.OCV_max_V-p.OCV_min_V)*soc-alpha*rc;
   b=p.R0_ohm+p.R1_ohm*(1-alpha)+(p.OCV_max_V-p.OCV_min_V)*dt/(3600*p.capacity_Ah);
   disc=a*a+4*b*req;
   if disc<0 || a<=0, infeasible=true; break; end
   I=2*req/(a+sqrt(disc)); % stable physical root
   I=min((1-soc)*p.capacity_Ah*3600/dt,max(-soc*p.capacity_Ah*3600/dt,I));
   [soc,V,rc]=battery_thevenin_model(soc,rc,I,dt,p);
   actual=I*V;
   unmet=unmet+max(0,actual-req)*dt/3600;
   curtailed=curtailed+max(0,req-actual)*dt/3600;
   if soc>1e-9 && soc<1-1e-9, maxerr=max(maxerr,abs(actual-req)); end
   X(k,:)=[soc*100,V,I];
  end
  valid=all(isfinite(X),2);
  if any(valid)
   minV=min(X(valid,2)); maxI=max(0,-min(X(valid,3))); minSOC=min(X(valid,1));
  else
   minV=NaN; maxI=NaN; minSOC=NaN;
  end
  pass=~infeasible && all(valid) && minV>=18 && minSOC>=s.battery.reserve_soc_pct && unmet<1e-6;
  row=table(labels(w),cases(c),X(end,1),minSOC,minV,maxI,maxI/p.capacity_Ah,unmet,curtailed,infeasible,maxerr,pass,'VariableNames',{'Weather','Case','FinalSOC_pct','MinSOC_pct','MinVoltage_V','PeakDischarge_A','PeakDischarge_Crate','Unserved_Wh','Curtailed_Wh','NoPowerSolution','MaxPowerResidual_W','PassProvisionalScreen'});
  R=[R;row]; traces{w,c}=X;
 end
end
disp(R); assert(all(R.MaxPowerResidual_W<1e-6),'Power coupling residual too high');
figure('Name','SCN-02 Thevenin screening');
yl=["SOC [%]","Terminal voltage [V]","Battery current [A]"];
for j=1:3
 subplot(3,1,j); hold on;
 for w=1:4, X=traces{w,3}; plot(t/60,X(:,j),'DisplayName',labels(w)); end
 grid on; ylabel(yl(j)); if j==1, yline(s.battery.reserve_soc_pct,'--','HandleVisibility','off'); legend('Location','best'); end
 if j==2, yline(18,'--','HandleVisibility','off'); end
end
xlabel('Mission time [min]');
% No actual BMS current limit or thermal model available. C-rate is a demand,
% not a pass criterion. Voltage violations are flagged, not simulated BMS trips.
% SOC is charge fraction, not identical to ideal energy fraction.
