% Step 2a: detrend, Chebyshev-I band-pass (zero phase), trim edge transients.
clear; close all; clc;
cfg = config();
load(fullfile(cfg.derivedDir, 'combined_dataset.mat'), 'combinedTable', 'channels', 'fs');

Wp = cfg.bandpass / (fs/2);
[z,p,k] = cheby1(cfg.chebOrder, cfg.chebRipple, Wp, 'bandpass');   % Chebyshev to preserve passband amplitude
[sos,g] = zp2sos(z,p,k);

preprocessedTable = combinedTable;
trim = cfg.trimSec * fs;
for i = 1:height(combinedTable)
    x = fillmissing(combinedTable.X{i}, 'linear');
    x = detrend(x);
    x = filtfilt(sos, g, x);
    preprocessedTable.X{i} = x(trim+1:end-trim, :);
    preprocessedTable.Duration(i) = size(preprocessedTable.X{i},1) / fs;
end

save(fullfile(cfg.derivedDir, 'preprocessed_dataset.mat'), 'preprocessedTable', 'channels', 'fs', '-v7.3');

% sanity figure: raw vs. filtered, first rest recording, channel Fz
i = 1; ch = find(strcmp(channels,'Fz'));
t = (0:size(combinedTable.X{i},1)-1)/fs;
fig = figure('Visible','off','Position',[100 100 900 400]);
plot(t, combinedTable.X{i}(:,ch), 'b'); hold on;
plot(t(trim+1:end-trim), preprocessedTable.X{i}(:,ch), 'r');
xlim([20 25]); grid on; xlabel('Time (s)'); ylabel('\muV');
legend('Raw','Filtered'); title(combinedTable.File(i) + " - Fz", 'Interpreter','none');
exportgraphics(fig, fullfile(cfg.resultsDir, 'preprocessing_check.png'), 'Resolution', 150);
