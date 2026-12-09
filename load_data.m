% Step 1: import all EDF files into one table (one row per subject x condition).
clear; close all; clc;
cfg = config();

info = readtable(fullfile(cfg.edfDir, 'subject-info.csv'));
info.Properties.VariableNames = {'Subject','Age','Gender','Year','NumSubtractions','CountQuality'};

edfFiles = dir(fullfile(cfg.edfDir, 'Subject*.edf'));
n = numel(edfFiles);
chVars = "EEG" + string(cfg.channels);   % edfread variable names, e.g. EEGFp1

Subject = strings(n,1); Condition = strings(n,1); File = strings(n,1);
Duration = zeros(n,1); X = cell(n,1);

for i = 1:n
    tok = regexp(edfFiles(i).name, '^(Subject\d+)_(\d)\.edf$', 'tokens', 'once');
    Subject(i)   = tok{1};
    condNames    = ["rest","task"];
    Condition(i) = condNames(str2double(tok{2}));   % _1 = background, _2 = arithmetic
    File(i)      = string(edfFiles(i).name);

    tt = edfread(fullfile(cfg.edfDir, edfFiles(i).name));
    x = zeros(height(tt)*cfg.fs, numel(chVars));
    for ch = 1:numel(chVars)
        x(:,ch) = vertcat(tt.(chVars(ch)){:});
    end
    X{i} = x;
    Duration(i) = size(x,1) / cfg.fs;
    fprintf('%s  %-4s  %6.1f s\n', Subject(i), Condition(i), Duration(i));
end

combinedTable = table(Subject, categorical(Condition, ["rest","task"]), File, Duration, X, ...
    'VariableNames', {'Subject','Condition','File','Duration','X'});
[~, loc] = ismember(combinedTable.Subject, info.Subject);
combinedTable.Age             = info.Age(loc);
combinedTable.Gender          = categorical(info.Gender(loc));
combinedTable.NumSubtractions = info.NumSubtractions(loc);
combinedTable.Group           = categorical(info.CountQuality(loc), [0 1], ["B","G"]);

channels = cfg.channels; fs = cfg.fs;
save(fullfile(cfg.derivedDir, 'combined_dataset.mat'), 'combinedTable', 'channels', 'fs', '-v7.3');
fprintf('Saved %d recordings from %d subjects.\n', n, numel(unique(Subject)));
