function Tcell = pv_cell_temperature(G,Tamb,wind,NOCT,U1)
% Preliminary steady-state NOCT-anchored heat loss model.
% G W/m2, Tamb degC, wind m/s (weather proxy, NOT flight airspeed).
% NOCT reference: 800 W/m2, 20 degC ambient, 1 m/s wind.
% U1 is an assumed wind heat-loss coefficient W/(m2 K)/(m/s).
% Not calibrated for an aircraft wing.
assert(isequal(size(G),size(Tamb),size(wind)));
assert(all(isfinite(G(:)) & G(:)>=0));
assert(all(isfinite(Tamb(:))));
assert(all(isfinite(wind(:)) & wind(:)>=0));
assert(isscalar(NOCT) && NOCT>20 && isfinite(NOCT));
assert(isscalar(U1) && U1>=0 && isfinite(U1));
U0=800/(NOCT-20)-U1;
assert(U0>0);
Tcell=Tamb+G./(U0+U1.*wind);
end
