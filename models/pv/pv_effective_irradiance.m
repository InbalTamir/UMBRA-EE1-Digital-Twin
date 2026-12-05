function [Gplane,DNI,DHI,zenith,azimuth] = pv_effective_irradiance(G,utc,lat,lon,tilt,surfaceAz,albedo)
% Preliminary isotropic-sky transposition with Erbs hourly decomposition.
% UTC datetime with TimeZone set; degrees; azimuth clockwise from north.
% G is horizontal global irradiance W/m2. No altitude correction or optical IAM.
% Solar geometry: NOAA fractional-year approximation (UTC).
% Erbs et al. (1982), Solar Energy 28(4), 293-302.
assert(isdatetime(utc) && ~isempty(utc.TimeZone));
utc.TimeZone='UTC';
assert(isequal(size(G),size(utc)));
assert(all(isfinite(G(:)) & G(:)>=0));
assert(isscalar(lat)&&abs(lat)<=90 && isscalar(lon)&&abs(lon)<=180);
assert(all(isfinite(tilt(:)) & tilt(:)>=0 & tilt(:)<=180));
assert(all(isfinite(surfaceAz(:))));
assert(isscalar(albedo)&&albedo>=0&&albedo<=1);
h=hour(utc)+minute(utc)/60+second(utc)/3600;
d=day(utc,'dayofyear');
yr=year(utc); n=365+(mod(yr,4)==0 & (mod(yr,100)~=0 | mod(yr,400)==0));
g=2*pi./n.*(d-1+(h-12)/24);
eq=229.18*(0.000075+0.001868*cos(g)-0.032077*sin(g)-0.014615*cos(2*g)-0.040849*sin(2*g));
dec=0.006918-0.399912*cos(g)+0.070257*sin(g)-0.006758*cos(2*g)+0.000907*sin(2*g)-0.002697*cos(3*g)+0.00148*sin(3*g);
H=deg2rad(mod(h*60+eq+4*lon,1440)/4-180);
east=-cos(dec).*sin(H);
north=cosd(lat).*sin(dec)-sind(lat).*cos(dec).*cos(H);
up=sind(lat).*sin(dec)+cosd(lat).*cos(dec).*cos(H);
zenith=acosd(max(-1,min(1,up)));
azimuth=mod(atan2d(east,north),360);
% Near horizon, avoid unstable division: treat horizontal GHI as diffuse.
I0=1361*(1+0.033*cos(2*pi*d./n));
valid=up>0.065;
kt=zeros(size(G)); kt(valid)=G(valid)./(I0(valid).*up(valid));
kt=max(0,min(1,kt));
f=ones(size(G));
a=valid & kt<=0.22; f(a)=1-0.09*kt(a);
a=valid & kt>0.22 & kt<=0.8; k=kt(a);
f(a)=0.9511-0.1604*k+4.388*k.^2-16.638*k.^3+12.336*k.^4;
a=valid & kt>0.8; f(a)=0.165;
DHI=G.*max(0,min(1,f)); DNI=zeros(size(G));
DNI(valid)=(G(valid)-DHI(valid))./up(valid);
cosAOI=east.*sind(tilt).*sind(surfaceAz)+north.*sind(tilt).*cosd(surfaceAz)+up.*cosd(tilt);
Gplane=DNI.*max(0,cosAOI)+DHI.*(1+cosd(tilt))/2+albedo.*G.*(1-cosd(tilt))/2;
end
