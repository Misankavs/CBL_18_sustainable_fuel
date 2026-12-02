function test = GetTestData(fastFile, engineSpeed_rpm, runInputs)
% Prepare KPI inputs for one FastDAQ/SlowDAQ operating point.
% Fuel properties and manual measurements are supplied by Simple.m.
% No list of dates, fuels or injection-timing settings is required.

if nargin < 2
    engineSpeed_rpm = 1500; % Nominal laboratory speed
end

if ~isscalar(engineSpeed_rpm) || ~isfinite(engineSpeed_rpm) || ...
        engineSpeed_rpm < 1200 || engineSpeed_rpm > 2750

    error('GetTestData:Speed', ...
        'Airflow calibration requires 1200-2750 rpm.');
end

%% Find the corresponding SlowDAQ file

[dataFolder, runName, extension] = fileparts(char(fastFile));

if ~strcmpi(extension, '.txt') || ~endsWith(runName, '_fdaq')
    error('GetTestData:File', ...
        'Expected a filename ending in _fdaq.txt.');
end

slowStem = regexprep(runName, '_fdaq$', '_sdaq');
slowFile = fullfile(dataFolder, [slowStem '.txt']);

%% Inputs for the selected operating point
% Unknown values remain NaN. No fuel properties are inferred from filenames.

if nargin < 3
    runInputs = struct();
end

if ~isstruct(runInputs) || ~isscalar(runInputs)
    error('GetTestData:Inputs', 'runInputs must be a scalar structure.');
end

inputNames = {'LHV_J_kg', 'Density_kg_m3', 'brakePower_W', ...
    'CO2Flow_kg_s', 'NOxFlow_kg_s'};

for iInput = 1:numel(inputNames)
    name = inputNames{iInput};

    if ~isfield(runInputs, name)
        runInputs.(name) = NaN;
    end

    value = runInputs.(name);
    if ~isnumeric(value) || ~isreal(value) || ~isscalar(value) || ...
            isinf(value) || value < 0
        error('GetTestData:InputValue', ...
            '%s must be a nonnegative scalar, or NaN if unknown.', name);
    end

    % A measured pollutant mass flow may be zero; power/properties must be positive.
    if iInput <= 3 && value == 0
        error('GetTestData:InputValue', ...
            '%s must be positive, or NaN if unknown.', name);
    end
end

test = table( ...
    string(runName), ...
    runInputs.LHV_J_kg, runInputs.Density_kg_m3, ...
    runInputs.brakePower_W, runInputs.CO2Flow_kg_s, ...
    runInputs.NOxFlow_kg_s, ...
    'VariableNames', {'TestName', 'LHV_J_kg', 'Density_kg_m3', ...
    'brakePower_W', 'CO2Flow_kg_s', 'NOxFlow_kg_s'});

%% Initialise SlowDAQ-dependent inputs

test.fuelFlow_kg_s = NaN;
test.airFlow_kg_s = NaN;
test.exhaustFlow_kg_s = NaN;
test.measuredAirFlow_kg_s = NaN;

test.intakeTemperature_K = NaN;
test.exhaustTemperature_K = NaN;
test.intakePressure_Pa = NaN;

test.engineSpeed_rpm = engineSpeed_rpm;
test.SlowFile = string(slowFile);

if ~isfile(slowFile)

    warning('GetTestData:SlowFile', ...
        ['Matching SlowDAQ not found: %s. ', ...
         'Dependent results remain NaN.'], slowFile);

    return
end

%% Read SlowDAQ using the existing function

try
    slow = ReadSlowDAQ(slowFile, engineSpeed_rpm);

catch problem

    warning('GetTestData:SlowRead', ...
        'Cannot read SlowDAQ: %s', problem.message);

    return
end

%% Check the measurements used for calculation

values = [
    slow.fuelFlow_kg_s(:)
    slow.intakeTemperature_K(:)
    slow.exhaustTemperature_K(:)
    slow.intakePressure_Pa(:)
    slow.airFlow_kg_s(:)
];

if isempty(slow.fuelFlow_kg_s) || ...
        any(~isfinite(values)) || ...
        any(slow.fuelFlow_kg_s < 0) || ...
        any(slow.intakeTemperature_K <= 0) || ...
        any(slow.exhaustTemperature_K <= 0) || ...
        any(slow.intakePressure_Pa <= 0) || ...
        any(slow.airFlow_kg_s <= 0)

    warning('GetTestData:SlowValues', ...
        'Invalid SlowDAQ values. Dependent results remain NaN.');

    return
end

%% Calculate means for this operating point
% Retain all rows. Slow samples are not paired to FastDAQ cycles.

test.fuelFlow_kg_s = mean(slow.fuelFlow_kg_s);
test.airFlow_kg_s = mean(slow.airFlow_kg_s);
test.exhaustFlow_kg_s = mean(slow.exhaustFlow_kg_s);

test.measuredAirFlow_kg_s = mean(slow.measuredAirFlow_kg_s);

test.intakeTemperature_K = mean(slow.intakeTemperature_K);
test.exhaustTemperature_K = mean(slow.exhaustTemperature_K);
test.intakePressure_Pa = mean(slow.intakePressure_Pa);

if test.fuelFlow_kg_s <= 0

    warning('GetTestData:FuelFlow', ...
        'Mean fuel flow is nonpositive; using NaN.');

    test.fuelFlow_kg_s = NaN;
end

warning('GetTestData:SteadyState', ...
    ['All SlowDAQ rows averaged. Confirm steady ', ...
     'operation before interpreting KPIs.']);

end