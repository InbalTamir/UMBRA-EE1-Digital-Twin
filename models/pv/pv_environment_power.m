function [P,out] = pv_environment_power(G,utc,Tamb,wind,windFrom,flight,pv,env)
% Preliminary integrated environmental PV model.
% flight fields: height_m, groundSpeed_ms, groundTrack_deg, tilt_deg, surfaceAz_deg.
% env fields: lat, lon, albedo, pressure_Pa, NOCT_C, U1, irradianceScale.
% irradianceScale is an explicit sensitivity parameter, NOT an altitude law.
% Ground weather wind is used for the uncalibrated thermal proxy only.
% Relative airspeed and density are reported for future calibrated models.
assert(isequal(size(G),size(Tamb),size(wind),size(windFrom),size(utc)));
assert(isscalar(env.irradianceScale)&&isfinite(env.irradianceScale)&&env.irradianceScale>=0);
[Ta,rho,Vair]=flight_environment(Tamb,flight.height_m,flight.groundSpeed_ms,flight.groundTrack_deg,wind,windFrom,env.pressure_Pa);
[Gplane,DNI,DHI,z,az]=pv_effective_irradiance(G.*env.irradianceScale,utc,env.lat,env.lon,flight.tilt_deg,flight.surfaceAz_deg,env.albedo);
Tcell=pv_cell_temperature(Gplane,Ta,wind,env.NOCT_C,env.U1);
P=pv_power_model(Gplane,pv.area_m2,pv.efficiency,pv.mppt_efficiency,Tcell,pv.temperature_coefficient_per_C);
out=struct('Gplane',Gplane,'DNI',DNI,'DHI',DHI,'Zenith_deg',z,'Azimuth_deg',az,'Ambient_C',Ta,'Density_kgm3',rho,'Airspeed_ms',Vair,'Cell_C',Tcell,'Efficiency',pv.efficiency.*max(0,1+pv.temperature_coefficient_per_C.*(Tcell-25)));
end
