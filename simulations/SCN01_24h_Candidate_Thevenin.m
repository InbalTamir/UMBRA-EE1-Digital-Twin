%% SCN-01 candidate A: provisional dynamic battery screening
clear; clc; close all;
root=fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'models','pv'),fullfile(root,'models','battery'));
s=jsondecode(fileread(fullfile(root,'scenarios','SCN-02_PDR_Parametric.json')));
files=["weather_nominal_20apr26_24h.csv","weather_sunny_01aug26_24h.csv"];
labels=["Nominal","Sunny"]; modes=["Reference","Stress"];
cap=700; mass=8; cruise=mass*9.81*14/(22*.8);
% Mock 6S equivalent; mean linear OCV is 21.6 V, so integral OCV*dQ = 700 Wh.
% R0/R1/C1 retained from earlier mock, not scaled or identified for new pack.
p=struct('capacity_Ah',cap/21.6,'R0_ohm',.05,'R1_ohm',.02,'C1_F',2000,'OCV_min_V',18,'OCV_max_V',25.2);
dt=1; t=(0:dt:86400-dt)'; dur=[s.phases.duration_s]'; dur(3)=86400-sum(dur([1 2 4 5]));
edges=[0;cumsum(dur)]; phase=discretize(t,edges);
prop=zeros(5,1); for k=1:5, prop(k)=s.phases(k).propulsion_W(1); end
prop(3)=cruise; alpha=exp(-dt/(p.R1_ohm*p.C1_F));
Q=p.capacity_Ah*3600; dv=p.OCV_max_V-p.OCV_min_V;
chem=@(z) Q*(p.OCV_min_V*z+dv*z.^2/2);
R=table(); traces=cell(2,2);
for w=1:2
 W=readtable(fullfile(root,'data','weather',files(w)),'TextType','string');
 assert(height(W)==24 && all(diff(W.Time_Hours)==1));
 hourly=scn02_weather_pv(W,W.Time_Hours,s.pv,"environment");
 local=datetime(string(W.Time_Local),'InputFormat','yyyy-MM-dd HH:mm:ss');
 i=find(hour(local)==0,1); assert(~isempty(i));
 base=hourly(mod(i-1+floor(t/3600),24)+1); base=base(:)*.65/s.pv.area_m2*.35/s.pv.efficiency;
 for c=1:2
  solarScale=1-.05*(c-1); propScale=1+.05*(c-1);
  pv=base*solarScale; load=prop(phase)*propScale+5;
  soc=1; rc=0; X=nan(numel(t),3); unmet=0; curtailed=0; loss0=0; loss1=0; quadrature=0; noSolution=false;
  for k=1:numel(t)
   req=pv(k)-load(k); a=p.OCV_min_V+dv*soc-alpha*rc;
   b=p.R0_ohm+p.R1_ohm*(1-alpha)+dv*dt/Q;
   disc=a*a+4*b*req;
   if disc<0 || a<=0, noSolution=true; break; end
   I=2*req/(a+sqrt(disc));
   I=min((1-soc)*Q/dt,max(-soc*Q/dt,I));
   % Provisional constant-voltage charging constraint at end of step.
   % V = a+b*I; only reduce charging, never force discharge.
   if I>0, I=min(I,max(0,(p.OCV_max_V-a)/b)); end
   oldSOC=soc; oldRC=rc;
   [soc,V,rc]=battery_thevenin_model(soc,rc,I,dt,p);
   actual=I*V; unmet=unmet+max(0,actual-req)*dt; curtailed=curtailed+max(0,req-actual)*dt;
   % Exact RC dissipation for constant current during step.
   steady=-p.R1_ohm*I; d=oldRC-steady; tau=p.R1_ohm*p.C1_F;
   loss0=loss0+I^2*p.R0_ohm*dt;
   loss1=loss1+(steady^2*dt+2*steady*d*tau*(1-alpha)+d^2*tau/2*(1-alpha^2))/p.R1_ohm;
   % End-point power approximation vs exact integrated terminal energy.
   meanRC=steady+d*tau*(1-alpha)/dt;
   meanOCV=p.OCV_min_V+dv*(oldSOC+soc)/2;
   quadrature=quadrature+I*(V-(meanOCV+I*p.R0_ohm-meanRC))*dt;
   X(k,:)=[100*soc,V,I];
  end
  valid=all(isfinite(X),2); n=nnz(valid);
  if n>0
   minSOC=min(X(valid,1)); minV=min(X(valid,2)); maxV=max(X(valid,2)); peak=max(0,-min(X(valid,3)));
  else
   minSOC=NaN; minV=NaN; maxV=NaN; peak=NaN;
  end
  rcEnergy=.5*p.C1_F*rc^2;
  residual=(chem(1)+sum(pv(1:n)-load(1:n))*dt+unmet-curtailed-chem(soc)-rcEnergy-loss0-loss1-quadrature)/3600;
  assert(abs(residual)<1e-5,'Dynamic energy accounting failed');
  pass=~noSolution&&n==numel(t)&&minSOC>=20&&minV>=18&&maxV<=25.2+1e-8&&unmet/3600<1e-6;
  R=[R;table(labels(w),modes(c),100*soc,minSOC,minV,maxV,peak,peak/p.capacity_Ah,unmet/3600,curtailed/3600,loss0/3600,loss1/3600,rcEnergy/3600,quadrature/3600,residual,noSolution,pass,'VariableNames',{'Weather','Mode','FinalSOC_pct','MinSOC_pct','MinVoltage_V','MaxVoltage_V','PeakDischarge_A','PeakDischarge_Crate','Unserved_Wh','Curtailed_Wh','R0Loss_Wh','R1Loss_Wh','RCStored_Wh','EndpointCorrection_Wh','Residual_Wh','NoPowerSolution','PassProvisionalScreen'})];
  traces{w,c}=X;
 end
end
disp(R);
figure('Name','SCN-01 candidate Thevenin voltage limited');
yl=["SOC [%]","Terminal voltage [V]","Current [A]"];
for j=1:3
 subplot(3,1,j); hold on;
 for w=1:2, for c=1:2
  X=traces{w,c}; plot(t/3600,X(:,j),'DisplayName',labels(w)+" "+modes(c));
 end,end
 grid on; ylabel(yl(j)); if j==1, yline(20,'--','HandleVisibility','off'); legend('Location','best'); end
 if j==2, yline(18,'--','HandleVisibility','off'); yline(25.2,'--','HandleVisibility','off'); end
end
xlabel('Elapsed mission time [h]');
% Charging voltage limited; discharge voltage violations flagged, not BMS trips. No current limits, temperature or SOH.
% Charge SOC differs from energy SOC. No additional lumped efficiency (avoid double counting).
% Endpoint correction explicitly reported; repeat at smaller dt for convergence.
