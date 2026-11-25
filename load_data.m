clear all;
close all;
clc;

% path to folder
folderPath = '/home/sakops/fh kaernten/amsa/eegmat-1.0.0/eeg-during-mental-arithmetic-tasks-1.0.0'; 
edfFiles = dir(fullfile(folderPath, '*.edf'));

numFiles = length(edfFiles);
if numFiles == 0
    error('No EDF Data found');
end

allData = {}; 
combinedTable = [];

for i = 1:numFiles
    filePath = fullfile(folderPath, edfFiles(i).name);
    fprintf('Lese Datei %d von %d: %s\n', i, numFiles, edfFiles(i).name);
    dataTT = edfread(filePath, 'DataRecordOutputType', 'vector');
    combinedTable = [combinedTable; dataTT]; 

end

% save at mat data type
save(fullfile(folderPath, 'combined_dataset.mat'), 'combinedTable');
disp('EDF Dateien wurden alle kombiniert.');

