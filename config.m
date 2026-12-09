function cfg = config()
% Central configuration shared by all pipeline scripts.

% light figures for reports (MATLAB >= R2025a defaults to the system theme)
try, s = settings; s.matlab.appearance.figure.GraphicsTheme.TemporaryValue = "light"; catch, end

cfg.root       = fileparts(mfilename('fullpath'));
cfg.edfDir     = fullfile(cfg.root, 'data', 'eeg');
cfg.derivedDir = fullfile(cfg.root, 'data', 'derived');
cfg.resultsDir = fullfile(cfg.root, 'results');
if ~isfolder(cfg.derivedDir), mkdir(cfg.derivedDir); end
if ~isfolder(cfg.resultsDir), mkdir(cfg.resultsDir); end

cfg.fs = 500;
cfg.channels = {'Fp1','Fp2','F3','F4','F7','F8','T3','T4','C3','C4','T5','T6', ...
                'P3','P4','O1','O2','Fz','Cz','Pz'};

% preprocessing
cfg.bandpass  = [0.5 45];   % Hz, Chebyshev type I
cfg.chebOrder = 4;
cfg.chebRipple = 0.5;       % dB
cfg.trimSec   = 2;          % cut filter/onset transients at both ends

% segmentation
cfg.winSec  = 4;
cfg.overlap = 0.5;

% Welch PSD inside each window
cfg.welchSec     = 2;
cfg.welchOverlap = 0.5;
cfg.nfft         = 1000;    % 0.5 Hz resolution at 500 Hz
cfg.fmax         = 45;      % keep PSD up to this frequency

% bands [lo hi) in Hz; Beta stops at 30 Hz (recordings carry a 30 Hz hardware filter)
cfg.bandNames = {'Delta','Theta','Alpha','Beta'};
cfg.bands     = [0.5 4; 4 8; 8 13; 13 30];
cfg.totalBand = [0.5 30];
end
