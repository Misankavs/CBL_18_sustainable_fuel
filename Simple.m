%% Info
% Toerental: 1500 RPM
% SOA van 4.2º voor TDC
% Resolutie van 0.2º CA
% Number of cycles is calculated from the selected FastDAQ file.
% 
%% init
if ~exist('batchFastFile','var')
    clearvars
    clc
    close all
end
addpath( "Functions","Nasa");
%% Units
mm      = 1e-3;dm=0.1;
bara    = 1e5;
MJ      = 1e6;
kWhr    = 1000*3600;
volperc = 0.01; % Emissions are in volume percentages
ppm     = 1e-6; % Some are in ppm (also a volume- not a mass-fraction)
g       = 1e-3;
s       = 1;
%% Load NASA maybe you need it at some point?
% Global (for the Nasa database in case you wish to use it).
global Runiv
Runiv = 8.314;
[SpS,El]        = myload('Nasa\NasaThermalDatabase.mat',{'Diesel','O2','N2','CO2','H2O'});
%% Engine geom data (check if these are correct)
Cyl.Bore                = 104*mm;
Cyl.Stroke              = 85*mm;
Cyl.CompressionRatio    = 21.5;
Cyl.ConRod              = 136.5*mm;
Cyl.TDCangle            = 0; % Initially 180 as shaft angle during the minimal V, actually angle=0
% -- Valve closing events can sometimes be seen in fast oscillations in the pressure signal (due
% to the impact when the Valve hits its seat).
CaIVO = -355;
CaIVC = -135;
CaEVO = 149;
CaEVC = -344;
CaSOI = -3.2;
% Write a function [V] = CylinderVolume(Ca,Cyl) that will give you Volume
% for the given Cyl geometry. If you can do that you can create pV-diagrams
%% Load data (if txt file)
if exist('batchFastFile','var')
    FullName = batchFastFile;
else
    FullName = fullfile('Data','Diesel_data', ...
    '20261124_0000002_group18_diesel_1.5_16_fdaq.txt');
end
dataIn          = table2array(readtable(FullName));
[Nrows,Ncols]   = size(dataIn);                    % Determine size of array
NdatapointsperCycle = 720/0.2; % This recording format: 3600 samples per cycle.
if Ncols < 2 || Nrows == 0 || mod(Nrows,NdatapointsperCycle) ~= 0
    error('FastDAQ must have CA/pressure columns and complete 3600-row cycles.');
end
if any(~isfinite(dataIn(:,1:2)), 'all')
    error('FastDAQ crank angle and pressure must contain finite numeric values.');
end
Ncycles = Nrows/NdatapointsperCycle; % Calculated from this file, not a fixed count.
Ca              = reshape(dataIn(:,1),[],Ncycles); % Both p and Ca are now matrices of size (NCa,Ncycles)
p               = reshape(dataIn(:,2),[],Ncycles)*bara; % type 'help reshape' in the command window if you want to know what it does (reshape is a Matlab buit-in command
%% Trial pressure reference using intake pressure

% Settings for the selected measurement. Change these for another fuel/run.
engineSpeed_rpm = 1500;

% Diesel/B7 REFERENCE values: confirm or replace for the actual fuel.
runInputs.LHV_J_kg = 43e6;
runInputs.Density_kg_m3 = 836.1;

% These are measurements for THIS operating point, not the whole experiment day.
% Keep NaN where a measurement is unavailable. Do not enter vol% or ppm here.
runInputs.brakePower_W = NaN;
runInputs.CO2Flow_kg_s = NaN;
runInputs.NOxFlow_kg_s = NaN;

test = GetTestData(FullName, engineSpeed_rpm, runInputs);

if ~isfinite(test.intakePressure_Pa) || test.intakePressure_Pa <= 0
    error('Valid intake pressure from SlowDAQ is required.');
end

% Preserve the original measurements.
pOriginal = p;

% Prepare the reference-selected pressure.
pPegged = pOriginal;
pressureOffset_Pa = zeros(1, Ncycles);

for iCycle = 1:Ncycles

    % Window around intake BDC, before compression TDC.
    referencePoints = ...
        Ca(:,iCycle) >= -185 & Ca(:,iCycle) <= -175;

    if ~any(referencePoints)
        error('No BDC reference samples in cycle %d.', iCycle);
    end

    cylinderPressureAtBDC = ...
        mean(pOriginal(referencePoints, iCycle));

    pressureOffset_Pa(iCycle) = ...
        test.intakePressure_Pa - cylinderPressureAtBDC;

    % Apply one constant offset to the complete cycle.
    pPegged(:,iCycle) = ...
        pOriginal(:,iCycle) + pressureOffset_Pa(iCycle);
end

% Subsequent calculations use reference-selected pressure.
p = pPegged;

fprintf('Mean intake pressure: %.4f bar\n', ...
    test.intakePressure_Pa / bara);

fprintf('Mean cylinder-pressure correction: %.4f bar\n', ...
    mean(pressureOffset_Pa) / bara);
%% Plotting 
f1=figure(1);
set(f1, 'Units', 'normalized', ...
    'Position', [0.05 0.15 0.8 0.65]);           % Just a size I like. Your choice
pp = plot(Ca,p/bara,'LineWidth',1);                 % Plots the whole matrix
xlabel('Ca');ylabel('p [bar]');                     % Always add axis labels
xlim([-360 360]);ylim('auto');                      % Matter of taste
iselect = min(10,Ncycles);                       % Use cycle 10, or the last available cycle.
line(Ca(:,iselect),p(:,iselect)/bara,'LineWidth',2,'Color','r');
YLIM = ylim;
% Add some extras to the plot
line([CaIVC CaIVC],YLIM,'LineWidth',1,'Color','b'); % Plot a vertical line at IVC. Just for reference not a particular reason.
line([CaEVO CaEVO],YLIM,'LineWidth',1,'Color','r'); % Plot a vertical line at EVO. Just for reference not a particular reason.
set(gca,'XTick',[-360:60:360],'XGrid','on','YGrid','on');        % I like specific axis labels. Matter of taste
title('All cycles in one plot.')
%% pV-diagram
V = CylinderVolume(Ca(:,iselect),Cyl);
f2 = figure(2);
set(f2, 'Units', 'normalized', ...
    'Position', [0.15 0.05 0.45 0.85]);             % Just a size I like. Your choice
subplot(2,1,1)
plot(V/dm^3,p(:,iselect)/bara);
xlabel('V [dm^3]');ylabel('p [bar]');               % Always add axis labels
xlim([0 0.8]);ylim('auto');                      % Matter of taste
set(gca,'XTick',[0:0.1:0.8],'XGrid','on','YGrid','on');        % I like specific axis labels. Matter of taste
title(sprintf('p-V diagram - linear scale (cycle %d)', iselect));
subplot(2,1,2)
loglog(V/dm^3,p(:,iselect)/bara);
xlabel('V [dm^3]');ylabel('p [bar]');               % Always add axis labels
xlim([0.02 0.8]);ylim('auto');                     % Matter of taste
set(gca,'XTick',[0.02 0.05 0.1 0.2 0.5 0.8],...
    'YTick',[0.5 1 2 5 10 20 50],'XGrid','on','YGrid','on');        % I like specific axis labels. Matter of taste

title(sprintf('p-V diagram - logarithmic scale (cycle %d)', iselect));
%% Mean p-V diagrams

% volume and average values across cycles
% Original volumes are retained for per-cycle work calculations.
Vall = CylinderVolume(Ca, Cyl);

% Use the first cycle's angles as the common averaging grid.
angleMean = Ca(:,1);

pForMean = p;
realignedCycles = [];

for iCycle = 1:Ncycles

    cycleAngles = Ca(:,iCycle);

    if any(diff(cycleAngles) <= 0)
        error('Crank angles are not increasing in cycle %d.', ...
            iCycle);
    end

    if any(abs(cycleAngles - angleMean) > 1e-6)

        % Interpolate pressure onto the common crank-angle grid.
        pForMean(:,iCycle) = interp1( ...
            cycleAngles, p(:,iCycle), angleMean, 'linear');

        realignedCycles(end+1) = iCycle; %#ok<SAGROW>
    end
end

if any(~isfinite(pForMean(:)))
    error('Pressure alignment failed. Check cycle coverage and data.');
end

% Average pressures at matching crank angles.
pMean = mean(pForMean, 2);

% Volume corresponding to the same common grid.
VMean = CylinderVolume(angleMean, Cyl);

fprintf('Cycles aligned before averaging: %s\n', ...
    mat2str(realignedCycles));

fMean = figure('Name', 'Mean p-V diagrams', ...
    'NumberTitle', 'off', ...
    'WindowStyle', 'normal');

set(fMean, 'Position', [200 100 600 800]);

% Linear scale
subplot(2, 1, 1);

plot(VMean / dm^3, pMean / bara, 'LineWidth', 1);

xlabel('V [dm^3]');
ylabel('p [bar]');
xlim([0 0.8]);
ylim('auto');

set(gca, 'XTick', 0:0.1:0.8, ...
    'XGrid', 'on', 'YGrid', 'on');

title('Mean p-V diagram - linear scale');

% Logarithmic scale
subplot(2, 1, 2);

loglog(VMean / dm^3, pMean / bara, 'LineWidth', 1);

xlabel('V [dm^3]');
ylabel('p [bar]');
xlim([0.02 0.8]);
ylim('auto');

set(gca, 'XTick', [0.02 0.05 0.1 0.2 0.5 0.8], ...
    'YTick', [0.5 1 2 5 10 20 50], ...
    'XGrid', 'on', 'YGrid', 'on');

title('Mean p-V diagram - logarithmic scale');

%% Indicated work

% Pressure for the selected cycle [Pa]
pCycle = p(:, iselect);

% Close the p-V loop
VClosed = [V(:); V(1)];
pClosed = [pCycle; pCycle(1)];

% Calculate indicated work [J]
Wi = trapz(VClosed, pClosed);

fprintf('Cycle %d: indicated work = %.2f J\n', iselect, Wi);

%% Mean indicated work across all cycles

WiAll = zeros(Ncycles, 1);

for iCycle = 1:Ncycles

    cyclePressure = p(:, iCycle);
    cycleVolume = Vall(:, iCycle);

    % Close the p-V loop
    pressureClosed = [cyclePressure; cyclePressure(1)];
    volumeClosed = [cycleVolume; cycleVolume(1)];

    WiAll(iCycle) = trapz(volumeClosed, pressureClosed);

end

WiMean = mean(WiAll);

fprintf('Mean indicated work across %d cycles: %.2f J\n', ...
    Ncycles, WiMean);

%% IMEP and indicated power

% Swept volume [m^3]
Vd = pi / 4 * Cyl.Bore^2 * Cyl.Stroke;

% IMEP for each cycle and its mean [bar]
IMEPAll_bar = WiAll / Vd / bara;
IMEPMean_bar = mean(IMEPAll_bar);

% Single-cylinder, four-stroke indicated power
indicatedPower_W = WiMean * engineSpeed_rpm / 120;
indicatedPower_kW = indicatedPower_W / 1000;

fprintf('Mean IMEP = %.3f bar\n', IMEPMean_bar);

fprintf('Indicated power at %.0f rpm = %.3f kW\n', ...
    engineSpeed_rpm, indicatedPower_kW);

%% Compare original and reference-selected pressure

figure('Name', 'Pressure reference check', ...
    'NumberTitle', 'off');

subplot(2,1,1);

plot(Ca(:,iselect), pOriginal(:,iselect)/bara, 'b');
hold on;
plot(Ca(:,iselect), pPegged(:,iselect)/bara, 'r');

xlabel('Crank angle [deg]');
ylabel('Pressure [bar]');
legend('As recorded', 'After reference', 'Location', 'best');
title(sprintf('Pressure comparison: cycle %d', iselect));
grid on;

subplot(2,1,2);

plot(Ca(:,iselect), pOriginal(:,iselect)/bara, 'b');
hold on;
plot(Ca(:,iselect), pPegged(:,iselect)/bara, 'r');

yline(test.intakePressure_Pa/bara, 'k--');

xlim([-200 -160]);
xlabel('Crank angle [deg]');
ylabel('Pressure [bar]');
legend('As recorded', 'After reference', ...
    'Intake pressure', 'Location', 'best');
title('Intake BDC reference region');
grid on;

%% Engine KPI

% Prepare inputs for the actual selected FastDAQ file.

IndicatedResults = table( ...
    test.TestName, ...
    WiMean, ...
    IMEPMean_bar, ...
    indicatedPower_kW, ...
    test.fuelFlow_kg_s * 1000, ...
    'VariableNames', { ...
    'TestName', ...
    'MeanWork_J', ...
    'MeanIMEP_bar', ...
    'IndicatedPower_kW', ...
    'FuelFlow_g_s'});

disp('INDICATED RESULTS AND FUEL FLOW');
disp(IndicatedResults);
% Calculate all four brake-specific KPIs.
KPI = CalculateKPI( ...
    test.brakePower_W, ...
    test.fuelFlow_kg_s, ...
    test.LHV_J_kg, ...
    test.CO2Flow_kg_s, ...
    test.NOxFlow_kg_s);

disp('INPUT DATA FOR THE SELECTED OPERATING POINT');

disp(test(:, { ...
    'TestName', ...
    'fuelFlow_kg_s', ...
    'airFlow_kg_s', ...
    'LHV_J_kg', ...
    'brakePower_W'}));

disp('BRAKE-SPECIFIC KPI');
disp(KPI);


%% mean pressure and Volume derivatives

dpMeandCa = gradient(pMean, Ca(:,1)); % The derivative of the mean pressure over the CA 

% Savitzky-Golay filter
sgolayOrder = 6; framelen = 35;    % These values will need some adjustments
psg = smoothdata(pMean, 'sgolay', framelen, 'Degree', sgolayOrder);dpsgdCa = gradient(psg, Ca(:, 1)); % Filtered pressure derivative

figure
plot(Ca(:,1), dpMeandCa, 'b', ...
     Ca(:,1), dpsgdCa, 'r'); % Plots The dp/dCa-Ca diagram, as seen in HB appendix
xlim([-60, 60])
legend('derrivative of mean pressure over crank angle', 'derrivative of filtered pressure over crank angle')

dVmeandCa = gradient(VMean, Ca(:, 1)); % The derivative of the mean volume over the CA

%% Preliminary gas temperature and NASA gamma
% Assumptions:
% - Fresh-air mass per cycle approximates trapped gas mass.
% - Gas composition is fixed at 21% O2 and 79% N2 by mole.
% - Residual gas, added fuel mass and combustion products are omitted.

angle = Ca(:,1);

% Evaluate the closed-cylinder part of the cycle only.
closed = angle >= CaIVC & angle < CaEVO;

if ~any(closed)
    error('No samples in the selected closed-cylinder interval.');
end

%% Fresh-air mass per cycle

if ~isfinite(test.airFlow_kg_s) || test.airFlow_kg_s <= 0
    error('A positive air mass flow is required.');
end

if ~isfinite(engineSpeed_rpm) || engineSpeed_rpm <= 0
    error('A positive engine speed is required.');
end

% Single-cylinder, four-stroke engine.
cyclesPerSecond = engineSpeed_rpm / 120;

mAir_cycle_kg = test.airFlow_kg_s / cyclesPerSecond;

% Preliminary approximation, not a measured trapped mass.
mGas_kg = mAir_cycle_kg;

%% Select the existing NASA species

iO2 = find(strcmp({SpS.Name}, 'O2'));
iN2 = find(strcmp({SpS.Name}, 'N2'));

if numel(iO2) ~= 1 || numel(iN2) ~= 1
    error('The NASA database must contain one O2 and one N2 entry.');
end

%% Mixture composition

% Mole fractions.
XO2 = 0.21;
XN2 = 0.79;

% Molar masses [kg/mol] from the supplied database.
MO2 = SpS(iO2).Mass;
MN2 = SpS(iN2).Mass;

Mair = XO2 * MO2 + XN2 * MN2;

% Convert mole fractions to mass fractions.
% CpNasa and CvNasa return mass-specific heat capacities.
YO2 = XO2 * MO2 / Mair;
YN2 = XN2 * MN2 / Mair;

% Mixture-specific gas constant [J/(kg K)].
Rair = Runiv / Mair;

%% Estimate gas temperature using pV = mRT

if any(~isfinite(psg(closed))) || any(psg(closed) <= 0)
    error('Check the pressure reference: positive pressure is required.');
end

T = nan(size(angle));

T(closed) = ...
    psg(closed) .* VMean(closed) / (mGas_kg * Rair);

% Conservative common range for the supplied O2/N2 coefficients.
% Invalid temperatures are not replaced or clipped.
if any(~isfinite(T(closed))) || ...
        any(T(closed) < 300 | T(closed) > 3500)

    error(['Estimated temperature outside 300-3500 K. ', ...
        'Check the pressure reference and mass estimate.']);
end

%% Temperature-dependent mixture heat capacities

Cp = nan(size(angle));
Cv = nan(size(angle));

Cp(closed) = ...
    YO2 * CpNasa(T(closed), SpS(iO2)) + ...
    YN2 * CpNasa(T(closed), SpS(iN2));

Cv(closed) = ...
    YO2 * CvNasa(T(closed), SpS(iO2)) + ...
    YN2 * CvNasa(T(closed), SpS(iN2));

%% Gamma

k = nan(size(angle));
k(closed) = Cp(closed) ./ Cv(closed);

if any(~isfinite(k(closed))) || ...
        any(k(closed) <= 1) || any(Cv(closed) <= 0)

    error('Invalid NASA heat capacities or gamma.');
end

%% Display model checks

fprintf('Estimated air mass per cycle: %.4f g\n', ...
    mAir_cycle_kg * 1000);

fprintf('Estimated gas temperature: %.1f to %.1f K\n', ...
    min(T(closed)), max(T(closed)));

fprintf('NASA air gamma: %.4f to %.4f\n', ...
    min(k(closed)), max(k(closed)));

figure;

subplot(2,1,1);
plot(angle, T);
xlim([CaIVC CaEVO]);
xlabel('Crank angle [deg]');
ylabel('Estimated gas temperature [K]');
title('Preliminary temperature: air mass approximation');
grid on;

subplot(2,1,2);
plot(angle, k);
xlim([CaIVC CaEVO]);
xlabel('Crank angle [deg]');
ylabel('Gamma [-]');
title('NASA gamma: fixed O2/N2 composition');
grid on;

%% Apparent heat release and preliminary CA

% Trial analysis bounds, not measured start/end of combustion.
analysisWindow_deg = [-30 100];

if analysisWindow_deg(1) < min(angle(closed)) || ...
        analysisWindow_deg(2) > max(angle(closed)) || ...
        analysisWindow_deg(1) >= analysisWindow_deg(2)

    error('Choose increasing bounds inside the closed-cylinder interval.');
end

%% Apparent heat-release rate

aROHR = nan(size(angle));

aROHR(closed) = ...
    k(closed) ./ (k(closed)-1) ...
    .* psg(closed) .* dVmeandCa(closed) ...
    + VMean(closed) ./ (k(closed)-1) ...
    .* dpsgdCa(closed);

%% Cumulative apparent heat

aHR = nan(size(angle));

% Integrate only within the closed-cylinder interval.
aHR(closed) = cumtrapz(angle(closed),aROHR(closed));

% Choose an integration zero.
% This does not remove negative heat-release rates.
qReference = interp1( ...
    angle(closed),aHR(closed),analysisWindow_deg(1));

aHR(closed) = aHR(closed) - qReference;

%% CA10, CA50 and CA90

[CA,target_J,netApparentHeat_J,CAstatus] = ...
    FindHeatReleaseAngles( ...
        angle(closed),aHR(closed),analysisWindow_deg);

CA10 = CA(1);
CA50 = CA(2);
CA90 = CA(3);

disp('PRELIMINARY CA: fractions of net apparent heat');
disp(table(CA10,CA50,CA90,netApparentHeat_J));
disp(CAstatus);

%% Heat-release plots

figure;

subplot(2,1,1);

plot(angle,aROHR,'b','LineWidth',1.5);
grid on;
xline(0);
yline(0);
xlim([-45 130]);

xlabel('Crank angle [deg]');
ylabel('aROHR [J/deg]');
title('PRELIMINARY aROHR: NASA air model');

subplot(2,1,2);

plot(angle,aHR,'b','LineWidth',1.5);
hold on;

plot( ...
    CA10,target_J(1),'o', ...
    CA50,target_J(2),'ro', ...
    CA90,target_J(3),'mo');

legend('aHR','CA10','CA50','CA90','Location','best');

grid on;
xline(0);
yline(0);
xline(analysisWindow_deg(1),'--');
xline(analysisWindow_deg(2),'--');
xlim([-45 130]);

xlabel('Crank angle [deg]');
ylabel('Cumulative apparent heat [J]');
title('PRELIMINARY CA: trial analysis interval');

%% Sensitivity to analysis boundaries
% Change the start or end independently.

trialIntervals = [
    -40  100
    -30   80
    -30  100
    -30  120
    -20  100
];

windowCA = nan(size(trialIntervals,1),3);
windowStatus = strings(size(trialIntervals,1),1);

for i = 1:size(trialIntervals,1)

    [caVariant,~,~,windowStatus(i)] = ...
        FindHeatReleaseAngles( ...
            angle(closed),aHR(closed),trialIntervals(i,:));

    windowCA(i,:) = caVariant(:)';
end

IntervalSensitivity = table( ...
    trialIntervals(:,1), ...
    trialIntervals(:,2), ...
    windowCA(:,1), ...
    windowCA(:,2), ...
    windowCA(:,3), ...
    windowStatus, ...
    'VariableNames', { ...
    'Start_deg','End_deg', ...
    'CA10_deg','CA50_deg','CA90_deg','Status'});

disp('ANALYSIS-INTERVAL SENSITIVITY');
disp(IntervalSensitivity);

%% Sensitivity to pressure filtering
% Recompute temperature and gamma for every filter setting.

filterLengths = unique([25;35;45;framelen]);

filterCA = nan(numel(filterLengths),3);

filterStatus = repmat( ...
    "Unavailable: invalid filter/model state", ...
    numel(filterLengths),1);

for i = 1:numel(filterLengths)

    len = filterLengths(i);

    if mod(len,2) ~= 1 || ...
            len <= sgolayOrder || len > numel(angle)
        continue
    end

    pVariant = smoothdata( ...
        pMean,'sgolay',len,'Degree',sgolayOrder);

    tVariant = ...
        pVariant(closed) .* VMean(closed) / (mGas_kg * Rair);

    if any(~isfinite(tVariant)) || ...
            any(tVariant < 300 | tVariant > 3500)
        continue
    end

    cpVariant = ...
        YO2 * CpNasa(tVariant,SpS(iO2)) + ...
        YN2 * CpNasa(tVariant,SpS(iN2));

    cvVariant = ...
        YO2 * CvNasa(tVariant,SpS(iO2)) + ...
        YN2 * CvNasa(tVariant,SpS(iN2));

    gVariant = cpVariant ./ cvVariant;

    if any(~isfinite(gVariant)) || ...
            any(gVariant <= 1) || any(cvVariant <= 0)
        continue
    end

    dpVariant = gradient(pVariant,angle);

    rateVariant = ...
        gVariant ./ (gVariant-1) ...
        .* pVariant(closed) .* dVmeandCa(closed) ...
        + VMean(closed) ./ (gVariant-1) ...
        .* dpVariant(closed);

    heatVariant = cumtrapz(angle(closed),rateVariant);

    [caVariant,~,~,filterStatus(i)] = ...
        FindHeatReleaseAngles( ...
            angle(closed),heatVariant,analysisWindow_deg);

    filterCA(i,:) = caVariant(:)';
end

FilterSensitivity = table( ...
    filterLengths, ...
    filterCA(:,1), ...
    filterCA(:,2), ...
    filterCA(:,3), ...
    filterStatus, ...
    'VariableNames', { ...
    'FilterLength','CA10_deg','CA50_deg','CA90_deg','Status'});

disp('FILTER SENSITIVITY');
disp(FilterSensitivity);





