% Step 2b: overlapping fixed-length windows, labelled via the recording row.
clear; close all; clc;
cfg = config();
load(fullfile(cfg.derivedDir, 'preprocessed_dataset.mat'), 'preprocessedTable', 'channels', 'fs');

winLen = cfg.winSec * fs;
hop    = round(winLen * (1 - cfg.overlap));

segmentedTable = preprocessedTable;
segmentedTable.X = [];
segmentedTable.Windows = cell(height(preprocessedTable), 1);   % {winLen x channels x nWin}, single
segmentedTable.NumWindows = zeros(height(preprocessedTable), 1);

for i = 1:height(preprocessedTable)
    x = preprocessedTable.X{i};
    starts = 1:hop:(size(x,1) - winLen + 1);
    w = zeros(winLen, size(x,2), numel(starts), 'single');
    for j = 1:numel(starts)
        w(:,:,j) = x(starts(j):starts(j)+winLen-1, :);
    end
    segmentedTable.Windows{i} = w;
    segmentedTable.NumWindows(i) = numel(starts);
end

windowSize = winLen;
save(fullfile(cfg.derivedDir, 'segmented_dataset.mat'), 'segmentedTable', 'channels', 'fs', 'windowSize', '-v7.3');
fprintf('Windows: rest=%d task=%d\n', ...
    sum(segmentedTable.NumWindows(segmentedTable.Condition=="rest")), ...
    sum(segmentedTable.NumWindows(segmentedTable.Condition=="task")));
