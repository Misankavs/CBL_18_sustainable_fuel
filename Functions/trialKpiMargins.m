function report = trialKpiMargins(t, work, workEarlier, vd, rpm, fuelSamples, co2, nox, molarMass)
% Each column is a KPI. The functions that produce the trial's point
% estimates are reused for the perturbations so KPI units stay consistent.
w = mean(work);
fuel = t.fuelFlow_kg_s;
base = evaluate(w, fuel, co2, nox);
names = string(base.Properties.VariableNames);
values = base{:,:};
n = width(base);
sources = ["Mean cycle work"; "Mean fuel flow"; "CO2 analyser"; "NOx analyser"];
u = nan(4,n);
% For stationary independent samples, u(mean) = sample SD / sqrt(N).
uWork = standardError(work);
uFuel = standardError(fuelSamples);
% AREX 40-D manual section 16. Use the larger of the listed absolute
% tolerance and 5% of reading; assume a rectangular distribution.
uCO2 = analyserU(co2, 0.3, 20);
uNOx = analyserU(nox, 25, 5000);
inputs = [w, fuel, co2, nox];
sigmas = [uWork,uFuel,uCO2,uNOx];
relevant = false(4,n);
for i = 1:4
    if ~isfinite(inputs(i))
        continue
    end
    step = max(abs(inputs(i))*1e-6, 1e-9);
    args = num2cell(inputs);
    args{i} = inputs(i) + step;
    shifted = evaluate(args{:});
    slope = (shifted{:,:} - values) / step;
    relevant(i,:) = isfinite(slope) & slope ~= 0;
    u(i,:) = abs(slope) * sigmas(i);
end

timed = evaluate(workEarlier, fuel, co2, nox);
deltaTiming = timed{:,:} - values;
report = table('Size',[0 5], 'VariableTypes', ...
    {'string','string','double','double','string'}, 'VariableNames', ...
    {'KPI','EntryType','Estimate','Margin','Interpretation'});
notes = ["SD of cycle work / sqrt(cycles), propagated"; ...
    "SD of SlowDAQ fuel flow / sqrt(samples), propagated"; ...
    "AREX CO2 tolerance / sqrt(3), propagated"; ...
    "AREX NOx tolerance / sqrt(3), propagated"];
for j = 1:n
    included = relevant(:,j) & isfinite(u(:,j));
    margin = NaN;
    status = "No quantified source";
    if ~isfinite(values(j))
        status = "Required input unavailable";
    elseif any(included)
        margin = norm(u(included,j));
        status = "Partial 1-standard-uncertainty; independent sources";
    end
    report(end+1,:) = {names(j),"Summary",values(j),margin,status};
    for i = find(relevant(:,j)).'
        report(end+1,:) = {names(j),sources(i),NaN,u(i,j),notes(i)};
    end
    if relevant(1,j) && isfinite(deltaTiming(j))
        report(end+1,:) = {names(j),"15 us timing scenario",NaN, ...
            deltaTiming(j),"Signed change for earlier pressure alignment; outside combined margin"};
    end
end

    function out = evaluate(workJ, fuelRate, co2Reading, noxReading)
        % A fuel-flow change affects both fuel input and estimated exhaust flow.
        exhaustMol = (t.exhaustFlow_kg_s + (fuelRate-fuel)) / molarMass;
        co2Rate = t.CO2Flow_kg_s;
        noxRate = t.NOxFlow_kg_s;
        if isfinite(co2Reading) && isfinite(exhaustMol) && exhaustMol > 0
            co2Rate = co2Reading/100 * exhaustMol * 0.0440095;
        end
        if isfinite(noxReading) && isfinite(exhaustMol) && exhaustMol > 0
            noxRate = noxReading/1e6 * exhaustMol * 0.0460055;
        end
        powerW = workJ * rpm / 120;
        outputs = CalculateKPI(t.brakePower_W,fuelRate,t.LHV_J_kg, ...
            co2Rate,noxRate,powerW);
        out = [table(workJ,workJ/vd/1e5,powerW/1000,fuelRate*1000, ...
            'VariableNames',{'MeanWork_J','MeanIMEP_bar','IndicatedPower_kW','FuelFlow_g_s'}), outputs];
    end
end