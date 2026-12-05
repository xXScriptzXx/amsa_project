clear; close all; clc;

folderPath = '/home/sakops/fh kaernten/amsa/eegmat-1.0.0/eeg-during-mental-arithmetic-tasks-1.0.0';

load(fullfile(folderPath, 'preprocessed_dataset.mat'));

segmentedTable = preprocessedTable; 

channels = setdiff(preprocessedTable.Properties.VariableNames, ...
    {'Filename'}, 'stable');

windowSize = 4*fs;

for i = 1:height(preprocessedTable)
    for ch = 1:length(channels)
        name = channels{ch};
        signal = preprocessedTable.(name){i};
        numWindows = floor(length(signal)/windowSize);
        signal = signal(1:numWindows*windowSize);
        segmentedTable.(name){i} = reshape(signal, windowSize, numWindows);
    end
end

save(fullfile(folderPath, 'segmented_dataset.mat'),'segmentedTable', 'fs', 'windowSize');

% first five signals
segments = segmentedTable{1,1}{1};
t = (0:windowSize-1)/fs;

figure;

for i = 1:min(5,size(segments,2))
    subplot(5,1,i);
    plot(t, segments(:,i));
    title("Segment " + i);
    xlabel('Time (s)');
    ylabel('Amplitude');
    grid on;

end

sgtitle('Segmented EEG Signal');