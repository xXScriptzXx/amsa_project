clear; close all; clc;

folderPath = '/home/sakops/fh kaernten/amsa/eegmat-1.0.0/eeg-during-mental-arithmetic-tasks-1.0.0';

edfFiles = dir(fullfile(folderPath, '*.edf'));
combinedTable = table();

for i = 1:length(edfFiles)
    filename = edfFiles(i).name;
    dataTT = edfread(fullfile(folderPath, filename));

    % combine data records within each channel
    for ch = 1:width(dataTT)
        signals{1,ch} = vertcat(dataTT{:,ch}{:});
    end

    % create one row per EDF file
    row = cell2table(signals,'VariableNames', dataTT.Properties.VariableNames);
    row.Filename = string(filename);
    combinedTable = [combinedTable; row];

end

save(fullfile(folderPath, 'combined_dataset.mat'), 'combinedTable');