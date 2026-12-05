clear; close all; clc;

folderPath = '/home/sakops/fh kaernten/amsa/eegmat-1.0.0/eeg-during-mental-arithmetic-tasks-1.0.0';

load(fullfile(folderPath, 'combined_dataset.mat'));

fs = 500;
preprocessedTable = combinedTable;

% select only signal columns
channels = setdiff(combinedTable.Properties.VariableNames, {'Filename'}, 'stable');

% design bandpass filter
n = 4;                       
Rp = 0.5;                   
Wp = [0.5 45] / (fs/2);      
[z,p,k] = cheby1(n, Rp, Wp, 'bandpass'); % chebyshev to preserve amplitudes
[sos,g] = zp2sos(z,p,k);

for i = 1:height(combinedTable)
    for ch = 1:length(channels)
        name = channels{ch};
        signal = combinedTable.(name){i};
        signal = fillmissing(signal, 'linear');
        signal = detrend(signal);
        signal = filtfilt(sos,g,signal);
        preprocessedTable.(name){i} = signal;
    end
end

save(fullfile(folderPath, 'preprocessed_dataset.mat'),'preprocessedTable', 'fs');

% first five signals
figure;

for i = 1:4
    original = combinedTable.(channels{1}){i};
    processed = preprocessedTable.(channels{1}){i};
    t = (0:length(original)-1)/fs;
    subplot(5,1,i);
    plot(t, original, 'b');
    hold on;
    plot(t, processed, 'r');

    title(preprocessedTable.Filename(i), 'Interpreter', 'none');
    xlabel('Time (s)');
    ylabel('Amplitude');
    legend('Original', 'Preprocessed');
    xlim([0 5]);
    grid on;

end
