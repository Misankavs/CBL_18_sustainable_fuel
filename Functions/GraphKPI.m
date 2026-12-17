function GraphKPI(graphTitle, varargin)
%GRAPHKPI undefined
%   undefined


 
for i = 1:numel(varargin)
    table = varargin{i};
    for k = 1:3
        Ca{k, i} =  table(table.TargetIMEP_bar == k*1.5, :).CaSOI;
        eta{k, i} =  table(table.TargetIMEP_bar == k*1.5, :).IndicatedEfficiency;
        ISFC{k, i} =  table(table.TargetIMEP_bar == k*1.5, :).ISFC_g_kWh;
        ISCO2{k, i} =  table(table.TargetIMEP_bar == k*1.5, :).ISCO2_g_kWh;
        ISNOx{k, i} =  table(table.TargetIMEP_bar == k*1.5, :).ISNOx_g_kWh;
    end
end

linetype = ["-", "--", ".-"];


   figure('Color', 'w'); 
  t = tiledlayout(2, 2, 'TileSpacing', 'compact', ...
       'Padding', 'compact');

     
   nexttile
   hold on
   for i = 1:numel(varargin)
   plot(Ca{1, i}, eta{1, i}*100, linetype(i) + "ob", MarkerFaceColor='blue')
   plot(Ca{2, i}, eta{2, i}*100, linetype(i) + "sr", MarkerFaceColor = 'Red')
   plot(Ca{3, i}, eta{3, i}*100, linetype(i) + "^g", MarkerFaceColor = 'Green')
   end
   title('Indicated Thermal Efficiency')
   xlabel('SOI (° BTDC)')
   ylabel('\eta_i (%)')
  ylim([0, 100])
   grid on
   hold off

   nexttile
   hold on
   for i = 1:numel(varargin)
   plot(Ca{1, i}, ISFC{1, i}, linetype(i) + 'ob', MarkerFaceColor='blue')
   plot(Ca{2, i}, ISFC{2, i}, linetype(i) + 'sr', MarkerFaceColor = 'Red')
   plot(Ca{3, i}, ISFC{3, i}, linetype(i) + '^g', MarkerFaceColor = 'Green');
   end
   title('Indicated Specific Fuel Consumption')
   xlabel('SOI (° BTDC)')
   ylabel('ISFC (g/kWh_i)')
   grid on

   nexttile
   hold on
   for i = 1:numel(varargin)
   plot(Ca{1, i}, ISCO2{1, i}, linetype(i) + 'ob', MarkerFaceColor='blue')
   plot(Ca{2, i}, ISCO2{2, i}, linetype(i) + 'sr', MarkerFaceColor = 'Red')
   plot(Ca{3, i}, ISCO2{3, i}, linetype(i) + '^g', MarkerFaceColor = 'Green');
   end
   title('Indicated Specific CO2')
   xlabel('SOI (° BTDC)')
   ylabel('ISCO2 (g/kWh_i)')
   grid on
   hold off

   nexttile
   hold on
   for i = 1:numel(varargin)
   plot(Ca{1, i}, ISNOx{1, i}, linetype(i) + 'ob', MarkerFaceColor='blue')
   plot(Ca{2, i}, ISNOx{2, i}, linetype(i) + 'sr', MarkerFaceColor = 'Red')
   plot(Ca{3, i}, ISNOx{3, i}, linetype(i) + '^g', MarkerFaceColor = 'Green');
   end
   title('Indicated Specific NOX')
   xlabel('SOI (° BTDC)')
   ylabel('ISNOx (g/kWh_i)')
   grid on
   hold off

   lgd = legend('1.5 bar', '3.0 bar', '4.5 bar');
   lgd.Layout.Tile = 'south';
   lgd.Orientation = 'horizontal';
   lgd.Title.String = 'Target IMEP';
   lgd.Box = "off";
title(t, graphTitle)
end