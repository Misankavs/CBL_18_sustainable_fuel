function u = standardError(samples)
u = NaN;
if numel(samples) >= 2 && all(isfinite(samples(:)))
    u = std(samples(:)) / sqrt(numel(samples));
end
end