%% SCN-01 feasibility envelope: ideal battery, exploratory loads
clear; clc; close all;
root=fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'models','pv'));
s=jsondecode(fileread(fullfile(root,'scenarios','SCN-02_PDR_Parametric.json')));
files=["weather_worstcase_5dec26.csv","weather_nominal_20apr26_24h.csv","weather_sunny_01aug26_24h.csv"];
labels=["Worst Case","Nominal","Sunny"];
dur=[s.phases.duration_s]'; dur(3)=86400-sum(dur([1 2 4 5]));
edges=[0;cumsum(dur)]; b=unique([edges;(0:3600:86400)']);
dt=diff(b)/3600; mid=(b(1:end-1)+b(2:end))/2;
phase=discretize(mid,edges);
p=zeros(5,1); for k=1:5, p(k)=s.phases(k).propulsion_W(1); end
reserve=s.battery.reserve_soc_pct/100;
R=table();
for w=1:3
 W=readtable(fullfile(root,'data','weather',files(w)),'TextType','string');
 assert(height(W)==24 && all(diff(W.Time_Hours)==1));
 hourly=scn02_weather_pv(W,W.Time_Hours,s.pv,"environment");
 local=datetime(string(W.Time_Local),'InputFormat','yyyy-MM-dd HH:mm:ss');
 % Circular replay of recorded daily PV profile, not a new weather forecast.
 for start=[0 6 10 12 18]
  i=find(hour(local)==start,1); assert(~isempty(i));
  idx=mod(i-1+floor(mid/3600),24)+1;
  pv=hourly(idx); pv=pv(:);
  for a=[.55 .6 .65]
   for cap=[350 400 450]
    for aux=[5 10 20 40]
     for cruise=[0 5 10 20 40 60 100]
      load=p(phase)+aux; load(phase==3)=cruise+aux;
      net=(pv*a/s.pv.area_m2-load).*dt;
      E=cap; mn=E; u=0;
      for k=1:numel(net)
       req=E+net(k); u=u+max(0,-req); E=min(cap,max(0,req)); mn=min(mn,E);
      end
      pass=mn>=reserve*cap-1e-8 && u<1e-8;
      cycle=pass && E>=cap-1e-8;
      R=[R;table(labels(w),start,a,cap,aux,cruise,sum(net),mn/cap*100,E/cap*100,u,pass,cycle,'VariableNames',{'Weather','StartHour','PVArea_m2','Battery_Wh','AuxTotal_W','CruisePropulsion_W','DailyNet_Wh','MinSOC_pct','FinalSOC_pct','Unserved_Wh','Pass24h','PassFullStartCycle'})];
     end
    end
   end
  end
 end
end
assert(height(R)==3780);
S=R(R.PVArea_m2==.65 & R.Battery_Wh==450,:);
disp(R(R.Pass24h & R.CruisePropulsion_W>=20,:));
for w=1:3
 z=S(S.Weather==labels(w),:);
 fprintf('%s: %d/%d pass 24h; %d full-start cycle passes\n',labels(w),nnz(z.Pass24h),height(z),nnz(z.PassFullStartCycle));
 for aux=[5 10 20 40]
  q=z(z.AuxTotal_W==aux & z.Pass24h,:);
  if isempty(q), fprintf('Aux %g W: no passing cruise\n',aux); else, fprintf('Aux %g W: max tested cruise %g W\n',aux,max(q.CruisePropulsion_W)); end
 end
end
figure('Name','SCN-01 exploratory feasibility');
for w=1:3
 subplot(1,3,w); z=S(S.Weather==labels(w),:);
 M=zeros(4,7);
 aa=[5 10 20 40]; cc=[0 5 10 20 40 60 100];
 for i=1:4, for j=1:7
  q=z(z.AuxTotal_W==aa(i)&z.CruisePropulsion_W==cc(j),:); M(i,j)=nnz(q.Pass24h);
 end,end
 imagesc(M,[0 5]); xticks(1:7); xticklabels(cc); yticks(1:4); yticklabels(aa); xlabel('Cruise propulsion [W]'); ylabel('Auxiliary total [W]'); title(labels(w)); colorbar;
end
% Color = number of passing departure hours out of five.
% Zero/low propulsion values are mathematical sensitivity, not viable flight claims.
% Full-start cycle is stricter than arbitrary initial SOC cyclic feasibility.
