%% SCN-01 targeted design margins; provisional sensitivity only
clear; clc; close all;
root=fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'models','pv'),fullfile(root,'models','battery'));
s=jsondecode(fileread(fullfile(root,'scenarios','SCN-02_PDR_Parametric.json')));
files=["weather_nominal_20apr26_24h.csv","weather_sunny_01aug26_24h.csv"];
labels=["Nominal","Sunny"];
% One-factor changes and two combined cases; 700 Wh fixed.
% Columns: mass kg, propulsion efficiency, auxiliary W, PV efficiency.
D=[8 .8 5 .35;7.8 .8 5 .35;7.5 .8 5 .35;8 .85 5 .35;8 .75 5 .35;8 .8 3 .35;8 .8 7.5 .35;8 .8 10 .35;8 .8 5 .30;8 .8 5 .40;7.8 .85 5 .35;7.5 .85 5 .35];
names=["Baseline","Mass -0.2 kg","Mass -0.5 kg","Prop eta 85%","Prop eta 75%","Aux 3 W","Aux 7.5 W","Aux 10 W","PV 30%","PV 40%","Combined 7.8 kg","Combined 7.5 kg"];
cap=700; p=struct('capacity_Ah',cap/21.6,'R0_ohm',.05,'R1_ohm',.02,'C1_F',2000,'OCV_min_V',18,'OCV_max_V',25.2);
dt=1; t=(0:dt:86400-dt)'; dur=[s.phases.duration_s]'; dur(3)=86400-sum(dur([1 2 4 5]));
edges=[0;cumsum(dur)]; phase=discretize(t,edges);
prop=zeros(5,1); for k=1:5, prop(k)=s.phases(k).propulsion_W(1); end
alpha=exp(-dt/(p.R1_ohm*p.C1_F)); Qc=p.capacity_Ah*3600; dv=7.2;
R=table();
for w=1:2
 W=readtable(fullfile(root,'data','weather',files(w)),'TextType','string');
 hourly=scn02_weather_pv(W,W.Time_Hours,s.pv,"environment");
 local=datetime(string(W.Time_Local),'InputFormat','yyyy-MM-dd HH:mm:ss');
 i=find(hour(local)==0,1); assert(~isempty(i));
 base=hourly(mod(i-1+floor(t/3600),24)+1); base=base(:);
 for c=1:size(D,1)
  mass=D(c,1); eta=D(c,2); aux=D(c,3); pe=D(c,4);
  prop(3)=mass*9.81*14/(22*eta);
  pv=base*.65/s.pv.area_m2*pe/s.pv.efficiency*.95;
  load=prop(phase)*1.05+aux;
  soc=1; rc=0; mn=1; minV=Inf; maxV=-Inf; peak=0; chargePeak=0; unmet=0; failed=false;
  for k=1:numel(t)
   req=pv(k)-load(k); a=18+dv*soc-alpha*rc;
   b=p.R0_ohm+p.R1_ohm*(1-alpha)+dv*dt/Qc;
   disc=a*a+4*b*req;
   if disc<0||a<=0, failed=true; break; end
   I=2*req/(a+sqrt(disc));
   I=min((1-soc)*Qc/dt,max(-soc*Qc/dt,I));
   if I>0, I=min(I,max(0,(25.2-a)/b)); end
   [soc,V,rc]=battery_thevenin_model(soc,rc,I,dt,p);
   unmet=unmet+max(0,I*V-req)*dt/3600;
   mn=min(mn,soc); minV=min(minV,V); maxV=max(maxV,V); peak=max(peak,-I); chargePeak=max(chargePeak,I);
  end
  pass=~failed&&mn>=.2&&minV>=18&&maxV<=25.2+1e-8&&unmet<1e-6;
  R=[R;table(labels(w),names(c),mass,8-mass,eta,aux,pe,prop(3),100*mn,100*soc,minV,maxV,peak,chargePeak,unmet,pass,pass&&mn>=.3,'VariableNames',{'Weather','Case','Mass_kg','MassMargin_kg','PropEfficiency','Aux_W','PVEfficiency','Cruise_W','MinSOC_pct','FinalSOC_pct','MinVoltage_V','MaxVoltage_V','PeakDischarge_A','PeakCharge_A','Unserved_Wh','Pass20','Pass30'})];
 end
end
assert(abs(R.MinSOC_pct(1)-24.3264488885658)<1e-6 && abs(R.MinSOC_pct(13)-25.9967012259479)<1e-6,'Baseline regression failed');
S=table(names',min(reshape(R.MinSOC_pct,12,2),[],2),all(reshape(R.Pass20,12,2),2),all(reshape(R.Pass30,12,2),2),'VariableNames',{'Case','WorstMinSOC_pct','BothPass20','BothPass30'});
disp(R); disp(S);
figure('Name','Targeted design margins'); bar(S.WorstMinSOC_pct); hold on; yline(20,'--'); yline(30,':'); grid on; xticklabels(names); xtickangle(45); ylabel('Worst seasonal minimum charge SOC [%]');
% Mass reduction assumes savings elsewhere, not smaller battery. Transition powers fixed.
% 40% PV and 85% propulsion efficiency are exploratory, not approved hardware.
% No actual current limits or new validation; baseline regression checks reuse of model.
