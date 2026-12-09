% Step 4: absolute and relative band power per window and channel.
clear; close all; clc;
cfg = config();
load(fullfile(cfg.derivedDir, 'psd_windows.mat'), 'PSD', 'meta', 'freqs', 'channels');

df = freqs(2) - freqs(1);
nB = size(cfg.bands,1);
inBand = @(b) freqs >= b(1) & freqs < b(2);

% integrate PSD over each band (rectangle rule on the 0.5 Hz grid)
absPower = zeros(size(PSD,1), nB, size(PSD,3));
for b = 1:nB
    absPower(:,b,:) = sum(PSD(:, inBand(cfg.bands(b,:)), :), 2) * df;
end
totalPower = sum(PSD(:, inBand(cfg.totalBand), :), 2) * df;
relPower = absPower ./ totalPower;        % implicit expansion over the band dimension

bandNames = cfg.bandNames;
save(fullfile(cfg.derivedDir, 'band_features.mat'), 'absPower', 'relPower', 'meta', 'bandNames', 'channels');
fprintf('Band features: %d windows x %d bands x %d channels\n', size(absPower));
