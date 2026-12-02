function airFlow_kg_s = GetAirflow(engineSpeed_rpm)
% Estimate air mass flow using the supplied calibration.
%
% Input:
% engineSpeed_rpm : engine speed [rpm]
%
% Output:
% airFlow_kg_s : estimated air mass flow [kg/s]
%
% Calibration data cover 1200-2750 rpm.

% Polynomial coefficients: output is in g/s
a = -1.6631e-6;
b = 0.0099246;
c = -2.659;

airFlow_g_s = a .* engineSpeed_rpm.^2 ...
    + b .* engineSpeed_rpm + c;

% Convert g/s to kg/s
airFlow_kg_s = airFlow_g_s * 1e-3;

end