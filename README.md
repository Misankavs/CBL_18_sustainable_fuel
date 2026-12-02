# Group 18 — MATLAB experiment analysis

**Run `Simple.m` to analyse one operating point:** one fuel, speed, load and commanded injection setting. It reads a FastDAQ/SlowDAQ pair and displays work, IMEP, indicated power, fuel flow and preliminary heat-release results.

Different fuels can have different numbers of tests and different timing sweeps. No fixed list of filenames or angles is required. The current import expects 3600 samples per cycle: 720° at 0.2° resolution.

## 1. Load and analyse your experiment

**Use the same code for every fuel. To change experiments, copy the measurement files into a data folder and select the file to analyse.** No manual import into the MATLAB Workspace is needed.

1. **Open the project folder in MATLAB.** Set **Current Folder** to the folder containing `Simple.m`, `Functions`, `Nasa` and `Data`.

2. **Create a folder for your measurements inside `Data`.** For example, create `HVO_data` for HVO measurements. Copy your original `.txt` files into it using Windows File Explorer or MATLAB's file panel. Keep both FastDAQ and SlowDAQ files and preserve their filenames. Existing diesel files can stay in their own folder:

   ```text
   Project folder/
     Simple.m
     Functions/
     Nasa/
     Data/
       Diesel_data/       diesel measurement files
       HVO_data/          your HVO measurement files
   ```

   Folder names are your choice. If you already have a measurement folder, you can copy that folder into `Data` instead. For multiple sessions with the same fuel, separate session folders can be used.

3. **Choose one FastDAQ file from your folder.** Its matching SlowDAQ must be beside it, with the same name except for the final suffix:

   ```text
   ..._fdaq.txt    select this file in Simple.m
   ..._sdaq.txt    found automatically by the code
   ```

   The `...` stands for the identical part of your actual filenames; do not rename the files to these examples.

4. **Tell `Simple.m` where that file is.** Open `Simple.m`, find `%% Load data (if txt file)` and change the `FullName` assignment in the `else` block. For the example `Data/HVO` folder:

   ```matlab
   FullName = fullfile('Data','HVO_data', ...
       'COPY_THE_EXACT_FASTDAQ_FILENAME_HERE');
   ```

   Replace the placeholder with the complete filename **including `.txt`**, keeping the quotes. Replace `HVO` if your folder has another name. If the file is in `Data/HVO/Session1`, use `fullfile('Data','HVO','Session1', 'YOUR_FILENAME_fdaq.txt')` with your actual filename.

   Before running, enter `clear batchFastFile` in the **Command Window** to remove any old file override.

5. **Set the speed and fuel properties.** Below `%% Trial pressure reference using intake pressure`, check these inputs:

   ```matlab
   engineSpeed_rpm = 1500;

   % Diesel/B7 reference examples: replace for the actual fuel.
   runInputs.LHV_J_kg = 43e6;
   runInputs.Density_kg_m3 = 836.1;

   % Measurements for the selected operating point; unknown = NaN.
   runInputs.brakePower_W = NaN;
   runInputs.CO2Flow_kg_s = NaN;
   runInputs.NOxFlow_kg_s = NaN;
   ```

   LHV is in **J/kg**, density in **kg/m³**, shaft power in **W** and pollutant mass flows in **kg/s**. Do not copy diesel properties to another fuel without checking them. Fuel properties can stay the same between runs of the same fuel; shaft power and emissions belong to each individual run.

6. **Save the script and click Run.** Run the whole `Simple.m`. Read `IndicatedResults`, `KPI`, the CA table and `CAstatus` in the Command Window. Inspect the p–V, pressure and heat-release plots. The example cycle is cycle 10, or the last available cycle if fewer were recorded.

7. **Save the results before choosing another file** using Section 4. To analyse the next operating point, change the filename in `FullName`, check the inputs and run again. To analyse another fuel, also change the folder and fuel properties.

**One run processes the selected pair, not every file in the folder.** You do not need to enter the number of tests or a list of injection angles, or edit a filename list in `GetTestData.m`.

## 2. Where the calculations happen

| File or section | What it does |
|---|---|
| `Functions/CylinderVolume.m` | Calculates cylinder volume from crank angle and engine geometry. |
| `Simple.m`: indicated work | Closes each p–V loop and integrates `p dV` using `trapz`; averages the cycle works. |
| `Simple.m`: IMEP and indicated power | Calculates `IMEP = mean work / Vd` and `Pi = mean work × rpm / 120`. `Vd` is swept volume; the power formula is for this single-cylinder, four-stroke engine. |
| `Functions/ReadSlowDAQ.m` and `GetTestData.m` | Convert units, find the paired file and average SlowDAQ readings. The recording must represent steady operation. |
| `Functions/GetAirflow.m` | Estimates airflow from speed using the existing calibration; the measured airflow channel is retained for reference. |
| `Simple.m`: temperature and gamma | Estimates temperature using `pV = mRT`; uses NASA O₂/N₂ heat capacities to calculate `gamma = Cp/Cv`. |
| `Simple.m`: heat release; `Functions/FindHeatReleaseAngles.m` | Calculate aROHR, integrate it to aHR and find CA10/50/90. |
| `Functions/CalculateKPI.m` | Calculates brake efficiency, BSFC, brake-specific CO₂ and NOx when their inputs are available. |

Keep the `Nasa` folder with the project. Helper functions are called by `Simple.m`; they do not need to be run separately.

## 3. Understand the preliminary results

- **Pressure reference:** each cycle is shifted so its mean pressure from −185° to −175° equals mean intake pressure. `pOriginal` keeps the original readings. This trial correction needs confirmation; it changes pressure peaks and heat release, but a constant offset does not change closed-loop work.
- **Temperature and gamma:** the model assumes the trapped gas mass equals fresh-air mass per cycle and uses 21% O₂ / 79% N₂ by mole. It does not track residual gas or combustion products. These are estimates, not measured cylinder temperatures.
- **Heat release:** smoothed mean pressure is used with gamma and volume derivatives to calculate aROHR [J/deg]. Integration gives aHR [J]. Negative values are retained; heat release is not forced to zero before TDC.
- **CA10/50/90:** the angles correspond to 10/50/90% of the net apparent heat increase within `analysisWindow_deg`, currently `[-30 100]`. They are preliminary and depend on the chosen interval and model. Read `CAstatus`, `IntervalSensitivity` and `FilterSensitivity` before reporting them.

Current smoothing is order 6 with a 35-sample window. The geometry, TDC reference and valve-event angles also need to match the installation. TDC is 0°; negative angles are before TDC and positive angles after it. Commanded injection timing is a separate setting from the calculated CA values.

## 4. Save and compare results

`Simple.m` currently **does not save results automatically**. Save before the next run clears the Workspace. After a successful complete run, the following Command Window commands save one folder per input filename:

```matlab
[~, runName] = fileparts(FullName);
outFolder = fullfile('Results', runName);
if ~exist(outFolder, 'dir')
    mkdir(outFolder);
end

Result = [IndicatedResults, KPI];
Result.Speed_rpm = engineSpeed_rpm;
Result.LHV_J_kg = test.LHV_J_kg;
Result.CA10_deg = CA10;
Result.CA50_deg = CA50;
Result.CA90_deg = CA90;
Result.CAstatus = string(CAstatus);
Result.WindowStart_deg = analysisWindow_deg(1);
Result.WindowEnd_deg = analysisWindow_deg(2);
Result.FilterLength_samples = framelen;
Result.FilterOrder = sgolayOrder;
writetable(Result, fullfile(outFolder, 'Summary.csv'));
writetable(IntervalSensitivity, fullfile(outFolder, 'Intervals.csv'));
writetable(FilterSensitivity, fullfile(outFolder, 'Filters.csv'));
```

Save figures from their windows. Re-exporting the same run overwrites its CSVs. Keep the code version and settings used for the results.

For comparisons, collect the summary rows in a spreadsheet and keep the fuel, source filename and commanded timing visible. Compare similar **measured IMEP** and speed, using the same processing settings. Sweeps do not need identical angles: show the measured points that exist. A higher pressure peak alone does not mean better efficiency, and fuel mass flow alone does not account for different heating values.

## 5. Why are `brakePower_W` and the brake-specific KPI still `NaN`?

**The required shaft-power measurement has not been supplied.** The listed FastDAQ and SlowDAQ channels do not contain brake power or torque. `GetTestData.m` therefore keeps the `NaN` entered in `runInputs.brakePower_W`; it cannot obtain shaft power from those files.

The code calculates **indicated power** from cylinder pressure. **Brake power** is power delivered at the shaft after mechanical losses. The same IMEP does not establish the same brake power, and indicated power must not be entered as brake power.

| Missing input | Affected output | How to obtain it |
|---|---|---|
| `brakePower_W` | All four brake KPI | Ask for the dynamometer/load-system power or torque record for each operating point, with units. |
| `LHV_J_kg` | Brake efficiency | Use the confirmed lower heating value for the actual fuel/blend. |
| `CO2Flow_kg_s` | Brake-specific CO₂ | Match analyser readings to the run and convert concentration to mass flow using a confirmed gas basis and exhaust-flow/composition method. |
| `NOxFlow_kg_s` | Brake-specific NOx | Same requirement, with the agreed NOx reporting convention. |

If measured **torque** is available instead of power, calculate:

```text
Brake power [W] = torque [Nm] × 2 × pi × speed [rpm] / 60
```

Enter the result in `runInputs.brakePower_W` **before** calling `GetTestData`, then rerun the analysis. With valid fuel flow, shaft power and LHV, brake efficiency and BSFC can be calculated even if the emissions outputs remain `NaN`.

`CalculateKPI.m` uses:

```text
Brake efficiency = brake power / (fuel mass flow × LHV)
BSFC [g/kWh]     = fuel mass flow / brake power × 3.6e9
BSCO2 [g/kWh]    = CO2 mass flow / brake power × 3.6e9
BSNOx [g/kWh]    = NOx mass flow / brake power × 3.6e9
```

Flows are in kg/s and power in W. Efficiency is a fraction; multiply by 100 for percent. Do not enter analyser vol% or ppm directly into the mass-flow fields. Dry/wet gas basis must be confirmed; the fuel being liquid or containing moisture does not determine it. FSN is a separate smoke reading.

If shaft measurements are unavailable, leave brake KPI as `NaN` and report indicated results separately. An assumed mechanical efficiency would require an agreed, justified model; the current code does not supply one.

## 6. Other questions for the supervisor

- Were the cylinder-pressure files already referenced, and are the trial BDC correction, TDC reference and valve angles appropriate?
- Does the airflow calibration apply to the engine used? Its current speed range is 1200–2750 rpm.
- Which fuel properties, gas-concentration basis and emissions-conversion method should be used?
- Is the preliminary gas model sufficient, and which interval should be used to report CA?

Work, IMEP, indicated power and fuel flow can be collected while these points are checked. Temperature, gamma and heat-release results remain preliminary.
