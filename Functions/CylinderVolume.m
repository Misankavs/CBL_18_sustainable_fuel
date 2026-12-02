function V = CylinderVolume(Ca, Cyl)
% Calculate cylinder volume using slider-crank geometry.
%
% Ca  : crank angle [degrees]
% Cyl : structure containing:
%   Bore             : cylinder bore [m]
%   Stroke           : piston stroke [m]
%   ConRod           : connecting rod length [m]
%   CompressionRatio : compression ratio [-]
%   TDCangle         : crank angle at top dead centre [degrees]
%
% V : cylinder volume [m^3], with the same dimensions as Ca

% Engine geometry
B  = Cyl.Bore;
S  = Cyl.Stroke;
l  = Cyl.ConRod;
cr = Cyl.CompressionRatio;
r  = S / 2;

% Piston area, displacement volume and clearance volume
Ap = pi * B^2 / 4;
Vd = Ap * S;
Vc = Vd / (cr - 1);

% Crank angle relative to top dead centre
theta = Ca - Cyl.TDCangle;

% Piston displacement measured from top dead centre
displacement = r + l - r .* cosd(theta) ...
    - sqrt(l^2 - r^2 .* sind(theta).^2);

% Cylinder volume
V = Vc + Ap .* displacement;

end