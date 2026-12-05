%% SCN-02 preliminary mission energy screening
clear; clc; close all;
root = fileparts(fileparts(mfilename('fullpath')));
s = jsondecode(fileread(fullfile(root,'scenarios','SCN-02_PDR_Parametric.json')));
addpath(fullfile(root,'models','pv'));
ph = s.phases;
dur = [ph.duration_s]';
names = string({ph.name})';
assert(all(dur > 0));
Pprop = zeros(numel(ph),3);
for k = 1:numel(ph)
    assert(numel(ph(k).propulsion_W)==3,'Expected three propulsion cases per phase');
    Pprop(k,:) = reshape(ph(k).propulsion_W,1,3);
end
assert(size(Pprop,2)==3);
Pload = Pprop + s.loads.avionics_W + s.loads.auxiliary_W;
Ppv = pv_power_model(s.environment.constant_irradiance_W_m2, ...
    s.pv.area_m2,s.pv.efficiency,s.pv.mppt_efficiency, ...
    s.pv.cell_temperature_C,s.pv.temperature_coefficient_per_C);
Eload = Pload .* (dur/3600);
Epv = Ppv .* dur/3600;
cap = s.battery.nominal_energy_Wh;
reserve = cap*s.battery.reserve_soc_pct/100;
E0 = cap*s.battery.initial_soc_pct/100;
E = zeros(numel(dur)+1,3); E(1,:) = E0;
unserved = zeros(size(Pload)); curtailed = unserved;
for k=1:numel(dur)
    requested = E(k,:) + Epv(k) - Eload(k,:);
    E(k+1,:) = min(cap,max(0,requested));
    unserved(k,:) = max(0,-requested);
    curtailed(k,:) = max(0,requested-cap);
end
residual = E0 + sum(Epv) + sum(unserved,1) - sum(Eload,1) - E(end,:) - sum(curtailed,1);
assert(all(abs(residual)<1e-8),'Energy accounting failure');
assert(all(E(:)>=0 & E(:)<=cap));
T = table(names,dur,Pload(:,1),Pload(:,2),Pload(:,3),Eload(:,1),Eload(:,2),Eload(:,3), ...
    'VariableNames',{'Phase','Duration_s','LoadLow_W','LoadMid_W','LoadHigh_W','EnergyLow_Wh','EnergyMid_Wh','EnergyHigh_Wh'});
disp(T);
summary = table(["Low";"Mid";"High"],sum(Eload,1)',(100*E(end,:)/cap)', ...
    (min(E,[],1)-reserve)',sum(unserved,1)', ...
    ((min(E,[],1)>=reserve)&(sum(unserved,1)<1e-8))', ...
    'VariableNames',{'Case','Demand_Wh','FinalSOC_pct','MinReserveMargin_Wh','Unserved_Wh','PassEnergyScreen'});
disp(summary);
fprintf('Illustrative mission duration: %.2f min\n',sum(dur)/60);
fprintf('PASS: energy accounting (ideal battery, constant phase loads).\n');
t = [0;cumsum(dur)]/60;
figure('Name','SCN-02 preliminary mission screening');
subplot(2,1,1); stairs(t,[Pload;Pload(end,:)]); grid on;
ylabel('Load [W]'); legend('Low','Mid','High');
subplot(2,1,2); plot(t,100*E/cap,'-o'); hold on;
yline(s.battery.reserve_soc_pct,'--'); grid on;
xlabel('Mission time [min]'); ylabel('SOC [%]'); legend('Low','Mid','High','Reserve');
% Phase-exact integration for piecewise constant loads, not a dynamic battery
% or proof of flight feasibility. Current/power/thermal constraints not checked.
