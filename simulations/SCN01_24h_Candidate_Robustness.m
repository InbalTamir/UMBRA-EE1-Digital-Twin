%% SCN-01 candidate robustness: ideal energy sensitivity
clear; clc; close all;
root=fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'models','pv'));
s=jsondecode(fileread(fullfile(root,'scenarios','SCN-02_PDR_Parametric.json')));
files=["weather_nominal_20apr26_24h.csv","weather_sunny_01aug26_24h.csv"];
labels=["Nominal","Sunny"];
dur=[s.phases.duration_s]'; dur(3)=86400-sum(dur([1 2 4 5]));
edges=[0;cumsum(dur)]; b=unique([edges;(0:3600:86400)']);
dt=diff(b)/3600; mid=(b(1:end-1)+b(2:end))/2; phase=discretize(mid,edges);
p=zeros(5,1); for k=1:5, p(k)=s.phases(k).propulsion_W(1); end
R=table(); reserve=.2;
for w=1:2
 W=readtable(fullfile(root,'data','weather',files(w)),'TextType','string');
 hourly=scn02_weather_pv(W,W.Time_Hours,s.pv,"environment");
 local=datetime(string(W.Time_Local),'InputFormat','yyyy-MM-dd HH:mm:ss');
 i=find(hour(local)==0,1); assert(~isempty(i));
 base=hourly(mod(i-1+floor(mid/3600),24)+1); base=base(:);
 for cap=[650 700]
  mass=7+(cap-450)/250; cruise=mass*9.81*14/(22*.8);
  for eta=[.30 .35]
   for solarScale=[1 .95 .9 .8]
    for propScale=[1 1.05 1.1 1.2]
     for aux=[5 7.5 10]
      for eff=[1 .98 .95]
       pv=base*.65/s.pv.area_m2*eta/s.pv.efficiency*solarScale;
       load=p(phase); load(phase==3)=cruise; load=load*propScale+aux;
       net=(pv-load).*dt; E=cap; mn=E; u=0; loss=0; curtailed=0;
       for j=1:numel(net)
        if net(j)>=0
         stored=net(j)*eff; loss=loss+net(j)-stored;
         curtailed=curtailed+max(0,E+stored-cap); E=min(cap,E+stored);
        else
         need=-net(j); drawn=min(E,need/eff);
         E=E-drawn; u=u+max(0,need-drawn*eff); loss=loss+drawn*(1-eff);
        end
        mn=min(mn,E);
       end
       assert(abs(cap+sum(net)+u-loss-curtailed-E)<1e-7);
       margin=mn-reserve*cap; pass=margin>=-1e-8&&u<1e-8;
       R=[R;table(labels(w),cap,eta,mass,solarScale,propScale,aux,eff,margin,100*mn/cap,100*E/cap,u,pass,'VariableNames',{'Weather','Battery_Wh','PVEfficiency','Mass_kg','SolarScale','PropulsionScale','Aux_W','OneWayStorageEfficiency','ReserveMargin_Wh','MinSOC_pct','FinalSOC_pct','Unserved_Wh','Pass24h'})];
      end
     end
    end
   end
  end
 end
end
assert(height(R)==1152);
Q=table();
for cap=[650 700]
 for eta=[.30 .35]
  z=R(R.Battery_Wh==cap&R.PVEfficiency==eta,:);
  nominal=z(z.SolarScale==1&z.PropulsionScale==1&z.Aux_W==5&z.OneWayStorageEfficiency==1,:);
  mild=z(z.SolarScale==.95&z.PropulsionScale==1.05&z.Aux_W==5&z.OneWayStorageEfficiency==.98,:);
  Q=[Q;table(cap,eta,min(nominal.ReserveMargin_Wh),min(mild.ReserveMargin_Wh),nnz(z.Pass24h),height(z),'VariableNames',{'Battery_Wh','PVEfficiency','NominalWorstMargin_Wh','MildCombinedWorstMargin_Wh','PassingCases','TestedCases'})];
 end
end
disp(Q); disp(R(R.SolarScale==.95&R.PropulsionScale==1.05&R.Aux_W==5&R.OneWayStorageEfficiency==.98,:));
figure('Name','Candidate robustness');
bar([Q.NominalWorstMargin_Wh Q.MildCombinedWorstMargin_Wh]); hold on; yline(0,'--'); grid on;
xticklabels(compose('%g Wh / %g%%',Q.Battery_Wh,100*Q.PVEfficiency)); ylabel('Worst seasonal reserve margin [Wh]'); legend('Nominal','Combined mild stress');
% Efficiency is a lumped one-way storage sensitivity, not Thevenin validation.
% Stress grid is not a probability distribution; no mass margin for 700 Wh.
