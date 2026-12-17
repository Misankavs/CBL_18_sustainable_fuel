
%% Input
folderDate = "20261203";  % Date of the experiment, YYYYMMDD

fuelType = "OME12.5"; % Type of fuel as a string, B7, HVO100, OME25, OME12.5, etc.

wantedVariables =["Run", "TargetIMEP_bar", "MeanIMEP_bar", "CaSOI"...
    "IndicatedEfficiency", "ISFC_g_kWh", "ISCO2_g_kWh", "ISNOx_g_kWh"];

graphKPI = "Yes"; % Should a graph of the KPIs be made "yes" for a graph
saveData = "No"; % Should the table and graphs be saved, "yes" to save
%% Make table

clear Table
folderName = "Results\"+ folderDate + "*";
folder = dir(folderName);
FileName = fullfile('Results', {folder.name}, 'metrics');

Table = readtable(FileName{1});

n = numel(FileName);
for i = 2 : n
    newTable = readtable(FileName{i});
    Table(end+1, :) = newTable(1, :);
end

TargetIMEP_bar = zeros(n, 1);
CaSOI = zeros(n, 1);

folderName = string({folder.name});

% The filter for the target IMEP and CA might need to be changed, depending
% on how they are indicated in the file name.

TargetIMEP_bar(contains(folderName,"_1.5")) = 1.5;
TargetIMEP_bar(contains(folderName,"_3.0")) = 3.0;
TargetIMEP_bar(contains(folderName,"_4.5")) = 4.5;

CaSOI(contains(folderName, "_14", IgnoreCase=true)) = 14;
CaSOI(contains(folderName, "_15", IgnoreCase=true)) = 15;
CaSOI(contains(folderName, "_16", IgnoreCase=true)) = 16;
CaSOI(contains(folderName, "_18", IgnoreCase=true)) = 18;
CaSOI(contains(folderName, "_21", IgnoreCase=true)) = 21;

Run = (1:n)';

Table = addvars(Table, TargetIMEP_bar, CaSOI, Before=1);
Table = sortrows(Table, ["TargetIMEP_bar", "CaSOI"]);
Table = addvars(Table, Run, Before=1);
Table.TestName = [];
wantedTable = Table(:, wantedVariables);

%% Overleaf table

row = string(wantedTable{:, :});
row = join(row, "&", 2);
row = join(row, "\\\\ \n");
fprintf(row)

%%
if graphKPI == "yes" | graphKPI == "Yes"
    if fuelType == "OME12.5"
        fuelName = "OME3 12.5%";
    elseif fuelType == "OME25"
        fuelName = "OME3 25%";
    else 
        fuelName = fuelType;
    end

graphTitle = "KPIs of " + fuelName;
GraphKPI(graphTitle, Table)
end

%% Save

if saveData == "yes" | saveData == "Yes"

outputFolder = "Results\"+ fuelType + "_Analysis_" + folderDate;
if ~isfolder(outputFolder)
    mkdir(outputFolder);
end

writetable(Table, fullfile(outputFolder, "Table.txt"));
exportgraphics(gcf, fullfile(outputFolder, "plot.png"), Resolution=300);

fprintf("\n Table and graphs were saved. \n")
end
%%
