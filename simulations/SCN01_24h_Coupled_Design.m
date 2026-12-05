%% SCN-01 exploratory coupled design screening
clear; clc; close all;
root=fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'models','pv'));
s=jsondecode(fileread(fullfile(root,'scenarios','SCN-02_PDR_Parametric.json')));
files=["weather_worstcase_5dec26.csv","weather_nominal_20apr26_24h.csv","weather_sunny_01aug26_24h.csv"];
labels=["Worst Case","Nominal","Sunny"];
dur=[s.phases.duration_s]'; dur(3)=86400-sum(dur([1 2 4 5]));
edges=[0;cumsum(dur)]; b=unique([edges;(0:3600:86400)']);
dt=diff(b)/3600; mid=(b(1:end-1)+b(2:end))/2; phase=discretize(mid,edges);
p=zeros(5,1); for k=1:5, p(k)=s.phases(k).propulsion_W(1); end
reserve=s.battery.reserve_soc_pct/100;
% Sensitivity only: 7 kg reference includes 450 Wh pack, same pack specific energy.
% No claim of actual pack specific energy or mass breakdown.
R=table();
for w=1:3
 W=readtable(fullfile(root,'data','weather',files(w)),'TextType','string');
 assert(height(W)==24 && all(diff(W.Time_Hours)==1));
 hourly=scn02_weather_pv(W,W.Time_Hours,s.pv,"environment");
 local=datetime(string(W.Time_Local),'InputFormat','yyyy-MM-dd HH:mm:ss');
 for start=[0 6 10 12 18]
  i=find(hour(local)==start,1); assert(~isempty(i));
  base=hourly(mod(i-1+floor(mid/3600),24)+1); base=base(:);
  for se=[150 200 250]
   for cap=[450 500 550 600 650 700 800 1000 1200 1500]
    mass=7+(cap-450)/se;
    cruise=mass*9.81*14/(22*.8);
    for eta=[.25 .30 .35]
     for aux=[5 10 20 40]
      pv=base*(.65/s.pv.area_m2)*(eta/s.pv.efficiency);
      load=p(phase)+aux; load(phase==3)=cruise+aux;
      net=(pv-load).*dt; cum=[0;cumsum(net)];
      minCap=max(cummax(cum)-cum)/(1-reserve);
      E=cap; mn=E; u=0; curtailed=0;
      for j=1:numel(net)
       req=E+net(j); u=u+max(0,-req); curtailed=curtailed+max(0,req-cap); E=min(cap,max(0,req)); mn=min(mn,E);
      end
      assert(abs(cap+sum(net)+u-curtailed-E)<1e-7);
      pass=mn>=reserve*cap-1e-8 && u<1e-8;
      assert(pass==(minCap<=cap+1e-7));
      R=[R;table(labels(w),start,se,cap,mass,eta,aux,cruise,sum(net),100*mn/cap,100*E/cap,pass,mass<=8,pass&&mass<=8,pass&&mass<=8&&E>=cap-1e-8,'VariableNames',{'Weather','StartHour','PackSpecificEnergy_Whkg','Battery_Wh','Mass_kg','PVEfficiency','Aux_W','Cruise_W','DailyNet_Wh','MinSOC_pct','FinalSOC_pct','Pass24h','WithinMass','PassMassAndEnergy','PassFullStartCycle'})];
     end
    end
   end
  end
 end
end
assert(height(R)==5400);
Q=table();
for w=1:3
 z=R(R.Weather==labels(w)&R.PassMassAndEnergy,:);
 fprintf('%s: %d passing mass and energy; %d full-start cycle\n',labels(w),height(z),nnz(z.PassFullStartCycle));
 if ~isempty(z)
  z=sortrows(z,{'Battery_Wh','PVEfficiency','Aux_W','Mass_kg'},{'ascend','ascend','descend','ascend'});
  Q=[Q;z(1,:)];
 end
end
disp(Q);
figure('Name','Coupled design sensitivity');
for w=1:3
 subplot(1,3,w); z=R(R.Weather==labels(w)&R.Aux_W==5,:);
 M=zeros(3,10); ee=[.25 .30 .35]; cc=[450 500 550 600 650 700 800 1000 1200 1500];
 for i=1:3, for j=1:10
  q=z(z.PVEfficiency==ee(i)&z.Battery_Wh==cc(j),:); M(i,j)=nnz(q.PassMassAndEnergy);
 end,end
 imagesc(M,[0 15]); xticks(1:10); xticklabels(cc); xtickangle(45); yticks(1:3); yticklabels(100*ee); xlabel('Battery [Wh]'); ylabel('PV efficiency [%]'); title(labels(w)); colorbar;
end
% Optimistic fixed L/D, speed and propulsion efficiency; no stall or polar check.
% PV efficiency scaling assumes same thermal coefficient, MPPT, mass and geometry.
% Transition power fixed; actual mass coupling may increase it.
% Circular weather replay; ideal battery. Expanded capacities are outside baseline.
