%% Inputs
folderName1 =  "OME12.5_Analysis_20261203";
folderName2 = "OME12.5_Analysis_20261202";

wantedVariables = ["IndicatedEfficiency", "ISFC_g_kWh", "ISCO2_g_kWh", "ISNOx_g_kWh"];

graphTitle = "KPIs Of OME3 12.5% Of Group 03 Compared To Group 47 ";



%% Read tables
clear table1 table2
table1 = readtable(("Results\" + folderName1 + "\Table.txt"));
table2 = readtable("Results\" + folderName2 + "\Table.txt");
IMEP1 = table1.TargetIMEP_bar;
IMEP2 = table2.TargetIMEP_bar;
SOI1 = table1.CaSOI;
SOI2 = table2.CaSOI;

%% Graph shared table
GraphKPI(graphTitle, table1, table2);

%% Filter for shared measurements
clear id1 id2
for i = [1.5, 3.0, 4.5]
id1(find(IMEP1 == i, 1):find(IMEP1 == i, 1, "last"))...
    = ismember(SOI1(IMEP1==i), SOI2(IMEP2==i));

id2(find(IMEP2 == i, 1):find(IMEP2 == i, 1, "last"))...
    = ismember(SOI2(IMEP2==i), SOI1(IMEP1==i));
end

fTable1 = table1(id1, :);
fTable2 = table2(id2, :);

%%
fTable1.IndicatedEfficiency = fTable1.IndicatedEfficiency .*100;
fTable2.IndicatedEfficiency = fTable2.IndicatedEfficiency .*100;
prTable = (fTable2(:, wantedVariables)./fTable1(:, wantedVariables)-1).*100;
prTable = addvars(prTable, fTable1.TargetIMEP_bar ,fTable1.CaSOI, 'Before', 1);
diffTable = fTable2(:, wantedVariables) - fTable1(:, wantedVariables);
diffTable = addvars(diffTable, fTable1.TargetIMEP_bar ,fTable1.CaSOI, 'Before', 1);

%%


row = string(diffTable{:, :});
row = join(row, "&", 2);
row = join(row, "\\\\ \n");
fprintf(row)
fprintf("\n \n \n")


 %%
 
 row = string(tt{:, :});
 row = join(row, "&", 2);
 row = join(row, "\\\\ \n");
 fprintf(row)
 fprintf('\n \n \n')
