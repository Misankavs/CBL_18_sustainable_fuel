function KPI = CalculateKPI(brakePower_W, fuelFlow_kg_s, ...
    LHV_J_kg, CO2Flow_kg_s, NOxFlow_kg_s, indicatedPower_W)
% Calculate KPIs for one engine operating point.
%
% Inputs:
% brakePower_W : mechanical shaft power [W]
% fuelFlow_kg_s: fuel mass flow rate [kg/s]
% LHV_J_kg     : lower heating value [J/kg]
% CO2Flow_kg_s : CO2 mass flow rate [kg/s]
% NOxFlow_kg_s : NOx mass flow rate [kg/s]
%
% Power, fuel flow and LHV must be positive.
% Use NaN for unavailable inputs.

% Energy supplied by the fuel per second [W]
fuelPower_W = fuelFlow_kg_s * LHV_J_kg;

% Brake thermal efficiency [-]
brakeEfficiency = brakePower_W / fuelPower_W;

% Conversion from kg/J to g/kWh
conversionFactor = 1000 * 3.6e6;

% Brake-specific fuel consumption and emissions [g/kWh]
BSFC_g_kWh = fuelFlow_kg_s / brakePower_W * conversionFactor;
BSCO2_g_kWh = CO2Flow_kg_s / brakePower_W * conversionFactor;
BSNOx_g_kWh = NOxFlow_kg_s / brakePower_W * conversionFactor;

% Net indicated power is optional for existing five-input callers.
if nargin < 6 || ~isfinite(indicatedPower_W) || indicatedPower_W <= 0
    indicatedPower_W = NaN;
end
% Results table
KPI = table(brakeEfficiency, BSFC_g_kWh, ...
    BSCO2_g_kWh, BSNOx_g_kWh, ...
    'VariableNames', {'BrakeEfficiency', 'BSFC_g_kWh', ...
    'BSCO2_g_kWh', 'BSNOx_g_kWh'});

KPI.IndicatedEfficiency = indicatedPower_W / fuelPower_W;
KPI.ISFC_g_kWh = fuelFlow_kg_s / indicatedPower_W * conversionFactor;
KPI.ISCO2_g_kWh = CO2Flow_kg_s / indicatedPower_W * conversionFactor;
KPI.ISNOx_g_kWh = NOxFlow_kg_s / indicatedPower_W * conversionFactor;
end
