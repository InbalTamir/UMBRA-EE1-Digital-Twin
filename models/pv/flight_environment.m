function [Ta,rho,Vair,Ve,Vn] = flight_environment(Tground,h,Vground,heading,wind,windFrom,pGround)
% Preliminary tropospheric lapse-rate and horizontal wind triangle.
% h: height above weather reference [m], 0..2000 for screening.
% Vground: horizontal ground speed [m/s], heading clockwise from north.
% windFrom: meteorological direction FROM north clockwise.
% pGround: assumed or measured reference pressure [Pa].
% Wind at flight altitude is assumed equal to weather reference wind.
% No vertical airspeed, wind shear, or irradiance altitude correction.
assert(all(isfinite(h(:)) & h(:)>=0 & h(:)<=2000));
assert(all(isfinite(Tground(:)) & Tground(:)>-100));
assert(all(isfinite(Vground(:)) & Vground(:)>=0));
assert(all(isfinite(wind(:)) & wind(:)>=0));
assert(all(isfinite(heading(:))) && all(isfinite(windFrom(:))));
assert(isscalar(pGround) && isfinite(pGround) && pGround>0);
L=0.0065; R=287.05; g=9.80665;
Ta=Tground-L.*h;
Tk=Ta+273.15; T0=Tground+273.15;
p=pGround.*(Tk./T0).^(g/(R*L));
rho=p./(R.*Tk);
Ve=Vground.*sind(heading)+wind.*sind(windFrom);
Vn=Vground.*cosd(heading)+wind.*cosd(windFrom);
Vair=hypot(Ve,Vn);
end
