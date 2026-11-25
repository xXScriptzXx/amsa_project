clear; close all; clc;

folderPath = '/home/sakops/fh kaernten/amsa/eegmat-1.0.0/eeg-during-mental-arithmetic-tasks-1.0.0';

load(fullfile(folderPath, 'combined_dataset.mat'));

% Extract first EEG channel (first 5 records)
data = combinedTable{1:5, 1};
signal = double(vertcat(data{:}));

% Sampling frequency
fs = 500;

% Preprocessing
signal = fillmissing(signal, 'linear');
signalProcessed = detrend(signal);

% Time axis
t = (0:length(signal)-1) / fs;

% Plot
figure;
plot(t, signal, 'b');
hold on;
plot(t, signalProcessed, 'r');

xlabel('Time (s)');
ylabel('Amplitude');
legend('Original', 'Preprocessed');
title('EEG Signal');
grid on;