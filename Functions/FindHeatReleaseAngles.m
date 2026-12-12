function [CA,target_J,totalHeat_J,status, q] = ...
    FindHeatReleaseAngles(angle,aHR,interval_deg, CaSOI)
% CA fractions of the net apparent heat increment in an explicit interval.
% Negative heat is retained. First upward crossings are used.

CA = nan(3,1);
target_J = nan(3,1);
totalHeat_J = NaN;
status = "Unavailable: invalid data or analysis interval";

angle = angle(:);
aHR = aHR(:);

if numel(angle) ~= numel(aHR) || numel(angle) < 3 || ...
        any(diff(angle) <= 0) || ...
        any(~isfinite(angle)) || any(~isfinite(aHR)) || ...
        numel(interval_deg) ~= 2 || ...
        any(~isfinite(interval_deg)) || ...
        interval_deg(1) >= interval_deg(2) || ...
        interval_deg(1) < angle(1) || ...
        interval_deg(2) > angle(end)|| ...
        interval_deg(1) >= CaSOI || ...
        interval_deg(2) < CaSOI
    return
end

% Include the exact interval boundaries through interpolation.
inside = angle > interval_deg(1) & angle < interval_deg(2);

a = [interval_deg(1); angle(inside); interval_deg(2)];
q = interp1(angle,aHR,a,'linear');

totalHeat_J = max(q(angle(inside)>=CaSOI))-min(q(angle(inside)>=CaSOI));

if ~isfinite(totalHeat_J) || totalHeat_J <= 0
    status = "Unavailable: no positive net heat increment";
    return
end

target_J = min(q) + [0.1; 0.5; 0.9] * totalHeat_J;

for i = 1:3

    j = find( ...
        q(1:end-1) < target_J(i) & ...
        q(2:end) >= target_J(i), ...
        1,'first');

    if ~isempty(j)
        CA(i) = a(j) ...
            + (target_J(i)-q(j)) / (q(j+1)-q(j)) ...
            * (a(j+1)-a(j));
    end
end

if any(~isfinite(CA))
    status = "Unavailable: one or more crossings not found";

elseif any(diff(q) < -1e-8 * max(1,max(abs(q))))
    status = ...
        "Provisional: nonmonotone heat; first upward crossings used";

else
    status = ...
        "Provisional: trial interval and approximate gas model";
end

end