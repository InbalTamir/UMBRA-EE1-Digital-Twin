%% fetch_tomorrow_weather.m
% Version: 2.0 (Local Run)
% Script to fetch 24-hour weather forecast data from Tomorrow.io,
% apply data quality flags, handle missing values, and export to CSV.

clear; clc;

% --- 1. User Configuration ---apiKey = getenv('TOMORROW_API_KEY');
assert(~isempty(apiKey), 'Set TOMORROW_API_KEY before fetching weather.');
lat = 32.1133;                % Latitude [deg] (Tel Aviv University)
lon = 34.8044;                % Longitude [deg] (Tel Aviv University)
scenarioName = 'weather_tlv_05dec2026_24h.csv'; % Output CSV filename

% --- 2. Fetch Data from Tomorrow.io API ---
baseUrl = 'https://api.tomorrow.io/v4/weather/forecast';
url = sprintf('%s?location=%.4f,%.4f&timesteps=1h&units=metric&apikey=%s', ...
    baseUrl, lat, lon, apiKey);

fprintf('Fetching weather data from Tomorrow.io...\n');
options = weboptions('Timeout', 30);

try
    rawData = webread(url, options);
catch ME
    error('API Request Failed (%s): %s', ME.identifier, ME.message);
end

% --- 3. Parse and Process 24-Hour Data ---
hourlyList = rawData.timelines.hourly;
numHours = min(24, length(hourlyList));

Time_UTC     = strings(numHours, 1);
Time_Local   = strings(numHours, 1);
Time_Hours   = (0:numHours-1)';
GHI_Wm2      = nan(numHours, 1);
Temp_C       = nan(numHours, 1);
Cloud_Pct    = nan(numHours, 1);
Wind_ms      = nan(numHours, 1);
Wind_Dir     = nan(numHours, 1);
GHI_Source   = strings(numHours, 1);
Quality_Flag = strings(numHours, 1);

for i = 1:numHours
    entry = hourlyList(i);
    vals  = entry.values;

    Time_UTC(i) = string(entry.time);
    
    % Convert UTC timestamp to local Israel time
    dt = datetime(entry.time(1:19), 'InputFormat', 'yyyy-MM-dd''T''HH:mm:ss', 'TimeZone', 'UTC');
    dt.TimeZone = 'Asia/Jerusalem';
    Time_Local(i) = string(datestr(dt, 'yyyy-mm-dd HH:MM:SS'));
    hr = hour(dt) + minute(dt)/60;

    % Extract meteorological fields (returns NaN if missing)
    Temp_C(i)    = getFieldSafe(vals, 'temperature');
    Cloud_Pct(i) = getFieldSafe(vals, 'cloudCover');
    Wind_ms(i)   = getFieldSafe(vals, 'windSpeed');
    Wind_Dir(i)  = getFieldSafe(vals, 'windDirection');

    hasMissingMet = isnan(Temp_C(i)) || isnan(Cloud_Pct(i)) || isnan(Wind_ms(i));

    % Check if solar GHI is returned by the API
    ghiApi = getFieldSafe(vals, 'solarGHI');
    
    if ~isnan(ghiApi) && ghiApi >= 0
        GHI_Wm2(i)    = ghiApi;
        GHI_Source(i) = "API_MEASURED";
        if hasMissingMet
            Quality_Flag(i) = "PARTIAL_MISSING_MET";
        else
            Quality_Flag(i) = "OK";
        end
    else
        % Fallback: Clear-sky diurnal irradiance model + cloud cover attenuation
        GHI_Source(i) = "MODEL_ESTIMATED";
        cloudForCalc  = Cloud_Pct(i);
        if isnan(cloudForCalc)
            cloudForCalc = 50;
        end

        if hr > 6.5 && hr < 17.0
            clearSkyGHI = 650 * sin(pi * (hr - 6.5) / (17.0 - 6.5));
            cloudFactor = 1 - 0.75 * (cloudForCalc / 100)^1.5;
            GHI_Wm2(i)  = clearSkyGHI * cloudFactor;
        else
            GHI_Wm2(i)  = 0;
        end

        if hasMissingMet
            Quality_Flag(i) = "ESTIMATED_GHI_MISSING_MET";
        else
            Quality_Flag(i) = "ESTIMATED_GHI";
        end
    end
end

% --- 4. Interpolate Isolated Missing Meteorological Data (if any) ---
metVars = {'Temp_C', 'Cloud_Pct', 'Wind_ms', 'Wind_Dir'};
for v = 1:length(metVars)
    varName = metVars{v};
    dataVec = eval(varName);
    nanIdx  = isnan(dataVec);
    if any(nanIdx) && sum(~nanIdx) >= 2
        dataVec(nanIdx) = interp1(Time_Hours(~nanIdx), dataVec(~nanIdx), Time_Hours(nanIdx), 'linear', 'extrap');
        eval([varName ' = dataVec;']);
        Quality_Flag(nanIdx) = Quality_Flag(nanIdx) + "_INTERPOLATED";
    end
end

% --- 5. Build Table and Export to CSV ---
T = table(Time_Hours, Time_UTC, Time_Local, GHI_Wm2, Temp_C, Cloud_Pct, Wind_ms, Wind_Dir, GHI_Source, Quality_Flag);

repoRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));
outputFolder = fullfile(repoRoot, 'data', 'weather');
if ~exist(outputFolder, 'dir')
    mkdir(outputFolder);
end

outputPath = fullfile(outputFolder, scenarioName);
writetable(T, outputPath);

fprintf('Success! Weather file saved to: %s\n', outputPath);
disp(T(1:6, :));

%% Helper Function: Safe Struct Field Extraction
function val = getFieldSafe(s, fieldName)
if isfield(s, fieldName) && ~isempty(s.(fieldName)) && ~isnan(double(s.(fieldName)))
    val = double(s.(fieldName));
else
    val = NaN;
end
end