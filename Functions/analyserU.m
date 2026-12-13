function u = analyserU(value, absoluteTolerance, upperRange)
u = NaN;
if isfinite(value) && value >= 0 && value <= upperRange
    u = max(absoluteTolerance,0.05*value) / sqrt(3);
end
end