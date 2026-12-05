%% fetch_nominal_20apr2026.m
% Version: 1.0 (05.12.2026)
% Fetches real historical 24-hour weather data for Tel Aviv University
% on 2026-04-20 (Spring / Nominal scenario) from Open-Meteo Archive API.

clear; clc;

lat = 32.1133; % Latitude [deg] (Tel Aviv University)
lon = 34.8044; % Longitude [deg] (Tel Aviv University)
targetDate = '2026-04-20';
fileName   = 'weather_nominal_24h.csv';
qFlag      = 'OK_REAL_SPRING_20APR2026';

repoRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));
outputFolder = fullfile(repoRoot, 'data', 'weather');
if ~exist(outputFolder, 'dir')
    mkdir(outputFolder);
end

url = sprintf(['https://archive-api.open-meteo.com/v1/archive?' ...
    'latitude=%.4f&longitude=%.4f&start_date=%s&end_date=%s&' ...
    'hourly=temperature_2m,cloud_cover,wind_speed_10m,wind_direction_10m,shortwave_radiation&' ...
    'wind_speed_unit=ms&timezone=Asia%%2FJerusalem'], ...
    lat, lon, targetDate, targetDate);

fprintf('Fetching real historical weather for %s (Nominal)...\n', targetDate);
options = weboptions('Timeout', 30);

try
    rawData = webread(url, options);
catch ME
    error('Open-Meteo API Request Failed (%s): %s', ME.identifier, ME.message);
end

h = rawData.hourly;
numHours = min(24, length(h.time));

Time_Hours   = (0:numHours-1)';
Time_Local   = strings(numHours, 1);
Time_UTC     = strings(numHours, 1);
GHI_Wm2      = double(h.shortwave_radiation(1:numHours));
Temp_C       = double(h.temperature_2m(1:numHours));
Cloud_Pct    = double(h.cloud_cover(1:numHours));
Wind_ms      = double(h.wind_speed_10m(1:numHours));
Wind_Dir     = double(h.wind_direction_10m(1:numHours));
GHI_Source   = repmat("OPEN_METEO_MEASURED", numHours, 1);
Quality_Flag = repmat(string(qFlag), numHours, 1);

for i = 1:numHours
    tStr = char(h.time{i});
    dtLoc = datetime(tStr, 'InputFormat', 'yyyy-MM-dd''T''HH:mm', 'TimeZone', 'Asia/Jerusalem');
    dtUtc = datetime(dtLoc, 'TimeZone', 'UTC');

    Time_Local(i) = string(datestr(dtLoc, 'yyyy-mm-dd HH:MM:SS'));
    Time_UTC(i)   = string(datestr(dtUtc, 'yyyy-mm-ddTHH:MM:SSZ'));
end

GHI_Wm2(GHI_Wm2 < 0) = 0;

T = table(Time_Hours, Time_UTC, Time_Local, GHI_Wm2, Temp_C, Cloud_Pct, ...
    Wind_ms, Wind_Dir, GHI_Source, Quality_Flag);

outPath = fullfile(outputFolder, fileName);
writetable(T, outPath);

fprintf('Success! Saved %s | Peak GHI: %.1f W/m^2 | Max Temp: %.1f C | Mean Cloud: %.1f%%\n', ...
    outPath, max(GHI_Wm2), max(Temp_C), mean(Cloud_Pct));
disp(T(10:15, :));