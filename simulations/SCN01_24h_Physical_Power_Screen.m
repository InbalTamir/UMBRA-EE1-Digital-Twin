%% SCN-01 physical cruise power screening
clear; clc; close all;
root=fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'models','pv'));
s=jsondecode(fileread(fullfile(root,'scenarios','SCN-02_PDR_Parametric.json')));
files=["weather_worstcase_5dec26.csv","weather_nominal_20apr26_24h.csv","weather_sunny_01aug26_24h.csv"];
labels=["Worst Case","Nominal","Sunny"];
% Reference ranges from preliminary baseline; efficiency is sensitivity only.
[m,v,ld,eta]=ndgrid([7 7.5 8],[14 15 17],[16 18 22],[.5 .65 .8]);
P=m.*9.81.*v./(ld.*eta);
A=table(m(:),v(:),ld(:),eta(:),P(:),'VariableNames',{'Mass_kg','Airspeed_ms','LiftDrag','PropulsionEfficiency','CruiseElectrical_W'});
disp(A(A.CruiseElectrical_W==min(P(:)),:));
dur=[s.phases.duration_s]'; dur(3)=86400-sum(dur([1 2 4 5]));
edges=[0;cumsum(dur)]; b=unique([edges;(0:3600:86400)']);
dt=diff(b)/3600; mid=(b(1:end-1)+b(2:end))/2;
phase=discretize(mid,edges);
p=zeros(5,1); for k=1:5, p(k)=s.phases(k).propulsion_W(1); end
cap=450; area=.65; reserve=s.battery.reserve_soc_pct/100;
R=table();
for w=1:3
 W=readtable(fullfile(root,'data','weather',files(w)),'TextType','string');
 assert(height(W)==24 && all(diff(W.Time_Hours)==1));
 hourly=scn02_weather_pv(W,W.Time_Hours,s.pv,"environment");
 local=datetime(string(W.Time_Local),'InputFormat','yyyy-MM-dd HH:mm:ss');
 for start=[0 6 10 12 18]
  i=find(hour(local)==start,1); assert(~isempty(i));
  pv=hourly(mod(i-1+floor(mid/3600),24)+1); pv=pv(:)*area/s.pv.area_m2;
  for aux=[5 10 20 40]
   for k=1:height(A)
    load=p(phase)+aux; load(phase==3)=A.CruiseElectrical_W(k)+aux;
    net=(pv-load).*dt; cum=[0;cumsum(net)];
    minCap=max(cummax(cum)-cum)/(1-reserve);
    areaBound=area*sum(load.*dt)/sum(pv.*dt);
    E=cap; mn=E; u=0;
    for j=1:numel(net)
     req=E+net(j); u=u+max(0,-req); E=min(cap,max(0,req)); mn=min(mn,E);
    end
    pass=mn>=reserve*cap-1e-8 && u<1e-8;
    assert(pass==(minCap<=cap+1e-7));
    R=[R;table(labels(w),start,aux,A.Mass_kg(k),A.Airspeed_ms(k),A.LiftDrag(k),A.PropulsionEfficiency(k),A.CruiseElectrical_W(k),minCap,areaBound,100*mn/cap,pass,'VariableNames',{'Weather','StartHour','Aux_W','Mass_kg','Airspeed_ms','LiftDrag','Efficiency','Cruise_W','MinCapacity_Wh','NeutralArea_m2','MinSOC_pct','Pass24h'})];
   end
  end
 end
end
assert(height(R)==4860);
Q=table();
for w=1:3
 for aux=[5 10 20 40]
  z=R(R.Weather==labels(w)&R.Aux_W==aux,:);
  [~,i]=min(z.MinCapacity_Wh);
  Q=[Q;z(i,:)];
 end
end
disp(Q); fprintf('Passing cases: %d/%d\n',nnz(R.Pass24h),height(R));
figure('Name','Physical cruise screening');
subplot(2,1,1); bar(reshape(Q.MinCapacity_Wh,4,3)'); hold on; yline(cap,'--'); xticklabels(labels); ylabel('Minimum capacity [Wh]'); legend('5 W','10 W','20 W','40 W'); grid on;
subplot(2,1,2); bar(reshape(Q.NeutralArea_m2,4,3)'); hold on; yline(area,'--'); xticklabels(labels); ylabel('Neutral PV area [m^2]'); grid on;
% Level steady flight only. L/D, speed and mass independently varied, not a validated polar.
% Fixed transition powers, ideal battery, circular weather replay, no mass feedback.
