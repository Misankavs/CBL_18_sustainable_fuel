function slow = ReadSlowDAQ(fileName, engineSpeed_rpm)
% Read a SlowDAQ file and convert its measurements to SI units.
%
% Expected columns:
% 1: fuel mass flow [g/s]
% 2: intake temperature [deg C]
% 3: exhaust temperature [deg C]
% 4: intake pressure [bar]
% 5: measured air mass flow [g/s]
%
% Measurements remain vectors; no averaging is performed here.

raw = readmatrix(fileName);

% Fuel mass flow: g/s -> kg/s
slow.fuelFlow_kg_s = raw(:, 1) * 1e-3;

% Temperatures: deg C -> K
slow.intakeTemperature_K = raw(:, 2) + 273.15;
slow.exhaustTemperature_K = raw(:, 3) + 273.15;

% Intake pressure: bar -> Pa
slow.intakePressure_Pa = raw(:, 4) * 1e5;

% AirFlow sensor [broken] reading for reference
slow.measuredAirFlow_kg_s = raw(:, 5) * 1e-3;

% Calculated air flow from function
slow.airFlow_kg_s = GetAirflow(engineSpeed_rpm);

% Estimated total exhaust mass flow during steady operation [kg/s]
slow.exhaustFlow_kg_s = slow.airFlow_kg_s + slow.fuelFlow_kg_s;
end