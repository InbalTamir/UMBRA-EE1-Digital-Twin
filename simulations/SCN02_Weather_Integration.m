%% SCN-02 weather integration — preliminary energy screening
clear; clc; close all;
root = fileparts(fileparts(mfilename('fullpath')));
s = jsondecode(fileread(fullfile(root,'scenarios','SCN-02_PDR_Parametric.json')));
addpath(fullfile(root,'models','pv'));
files = ["weather_tlv_worstcase_51226_24h.csv","weather_nominal_20apr26_24h.csv","weather_sunny_01aug26_24h.csv"];
labels = ["No Solar","Worst Case","Nominal","Sunny"];
startHour = 12; % local clock, illustrative common departure
ph = s.phases;
dur = [ph.duration_s]';
edges = [0;cumsum(dur)];
dt = s.dt_s;
t = (0:dt:edges(end)-dt)';
phase = discretize(t,edges);
Pprop = zeros(numel(ph),3);
for k=1:numel(ph)
    Pprop(k,:) = reshape(ph(k).propulsion_W,1,3);
end
loadW = Pprop(phase,:) + s.loads.avionics_W + s.loads.auxiliary_W;
cap = s.battery.nominal_energy_Wh;
reserve = cap*s.battery.reserve_soc_pct/100;
E0 = cap*s.battery.initial_soc_pct/100;
G = zeros(numel(t),4);
for w=1:3
    W = readtable(fullfile(root,'data','weather',files(w)), 'TextType','string');
    local = datetime(string(W.Time_Local),'InputFormat','yyyy-MM-dd HH:mm:ss');
    assert(height(W)==24 && all(hours(diff(local))==1),'Invalid hourly weather timeline');
    assert(all(isfinite(W.GHI_Wm2) & W.GHI_Wm2>=0),'Invalid GHI');
    i = find(hour(local)==startHour,1);
    assert(~isempty(i),'Departure not covered');
    query = W.Time_Hours(i)+t/3600;
    assert(max(query)<=W.Time_Hours(end),'Mission exceeds recorded data');
    % Preliminary linear interpolation; archive hourly averages are not instantaneous observations.
    G(:,w+1) = interp1(W.Time_Hours,W.GHI_Wm2,query,'linear');
    fprintf('%s: %s | GHI source: %s\n',labels(w+1),string(local(i)),strjoin(unique(string(W.GHI_Source)),', '));
end
% Hold cell temperature fixed to isolate irradiance effect. Ambient is not cell temperature.
pvW = pv_power_model(G,s.pv.area_m2,s.pv.efficiency,s.pv.mppt_efficiency,s.pv.cell_temperature_C,s.pv.temperature_coefficient_per_C);
R = table();
socMid = zeros(numel(t)+1,4);
for w=1:4
    for c=1:3
        E = zeros(numel(t)+1,1); E(1)=E0;
        unserved=0; curtailed=0;
        for k=1:numel(t)
            requested=E(k)+(pvW(k,w)-loadW(k,c))*dt/3600;
            unserved=unserved+max(0,-requested);
            curtailed=curtailed+max(0,requested-cap);
            E(k+1)=min(cap,max(0,requested));
        end
        epv=sum(pvW(:,w))*dt/3600;
        demand=sum(loadW(:,c))*dt/3600;
        residual=E0+epv+unserved-demand-E(end)-curtailed;
        assert(abs(residual)<1e-6,'Energy accounting failure');
        cases=["Low","Mid","High"];
        row=table(labels(w),cases(c),epv,demand,100*E(end)/cap,min(E)-reserve,unserved,curtailed,min(E)>=reserve && unserved<1e-8, ...
            'VariableNames',{'Weather','Case','PV_Wh','Demand_Wh','FinalSOC_pct','MinReserveMargin_Wh','Unserved_Wh','Curtailed_Wh','PassEnergyScreen'});
        R=[R;row];
        if c==2, socMid(:,w)=100*E/cap; end
    end
end
disp(R);
assert(max(abs(R.Demand_Wh(1:3)-[99.5;157.4166666667;215.3333333333]))<1e-6,'No-solar regression failed');
fprintf('PASS: energy accounting and SCN-02 no-solar regression.\n');
figure('Name','SCN-02 weather integration');
subplot(3,1,1); plot(t/60,G); grid on; ylabel('GHI [W/m^2]'); legend(labels);
subplot(3,1,2); plot(t/60,pvW); grid on; ylabel('PV [W]');
subplot(3,1,3); plot([t;edges(end)]/60,socMid); hold on; yline(s.battery.reserve_soc_pct,'--'); grid on; ylabel('SOC [%]'); xlabel('Mission time [min]');
% Ideal battery; horizontal irradiance proxy; no altitude, attitude, wind,
% thermal, current or voltage constraints. No claim of flight feasibility.
