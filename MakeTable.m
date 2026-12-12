
%% Input
folderDate = "20261203";  % Date of the experiment, YYYYMMDD

wantedVariables =["Run", "TargetIMEP_bar"...    
    , "CaSOI" , "CA10_deg", "CA50_deg", "CA90_deg", "CA10to90_deg"];

%% Make table

folderName = "Results\"+ folderDate + "*";
folder = dir(folderName);
FileName = fullfile('Results', {folder.name}, 'metrics');

table = readtable(FileName{1});

n = numel(FileName);
for i = 2 : n
    newTable = readtable(FileName{i});
    table(end+1, :) = newTable(1, :);
end

TargetIMEP_bar = zeros(n, 1);
CaSOI = zeros(n, 1);

folderName = string({folder.name});

TargetIMEP_bar(contains(folderName,"_1.5")) = 1.5;
TargetIMEP_bar(contains(folderName,"_3.0")) = 3.0;
TargetIMEP_bar(contains(folderName,"_4.5")) = 4.5;

CaSOI(contains(folderName, "_14")) = 14;
CaSOI(contains(folderName, "_15")) = 15;
CaSOI(contains(folderName, "_16")) = 16;
CaSOI(contains(folderName, "_18")) = 18;
CaSOI(contains(folderName, "_21")) = 21;

Run = (1:n)';

table = addvars(table,Run, TargetIMEP_bar, CaSOI, Before=1);
wantedTable = table(:, wantedVariables);

%% Overleaf table

row = string(wantedTable{:, :});
row = join(row, "&", 2);
row = join(row, "\\\\ \n");
fprintf(row)

%%





