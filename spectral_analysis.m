% Step 3: DFT/FFT demonstration and Welch PSD for every window.
clear; close all; clc;
cfg = config();
load(fullfile(cfg.derivedDir, 'segmented_dataset.mat'), 'segmentedTable', 'channels', 'fs', 'windowSize');

%% DFT vs FFT on one window (Fz, first rest window of the first subject)
ch = find(strcmp(channels,'Fz'));
x  = double(segmentedTable.Windows{1}(:, ch, 1));
N  = numel(x);
w  = hann(N);
xw = x .* w;

tic; n = (0:N-1)'; k = 0:N-1;
X_dft = exp(-2j*pi*(k')*(n')/N) * xw;     % direct O(N^2) DFT
tDft = toc;
tic; X_fft = fft(xw); tFft = toc;
fprintf('max |DFT-FFT| = %.2e  (DFT %.4f s, FFT %.6f s)\n', max(abs(X_dft - X_fft)), tDft, tFft);

f1   = (0:N/2)' * fs / N;
amp  = abs(X_fft(1:N/2+1)) * 2 / sum(w);
[pxxDemo, fDemo] = pwelch(x, hann(cfg.welchSec*fs), cfg.welchSec*fs*cfg.welchOverlap, cfg.nfft, fs);

fig = figure('Visible','off','Position',[100 100 1000 700]);
subplot(3,1,1); plot((0:N-1)/fs, x); grid on; xlabel('Time (s)'); ylabel('\muV'); title('Window (Fz)');
subplot(3,1,2); plot(f1, amp); xlim([0 45]); grid on; xlabel('Hz'); ylabel('|X(f)| (\muV)'); title('FFT amplitude spectrum (Hann)');
subplot(3,1,3); semilogy(fDemo, pxxDemo); xlim([0 45]); grid on; xlabel('Hz'); ylabel('\muV^2/Hz'); title('Welch PSD');
exportgraphics(fig, fullfile(cfg.resultsDir, 'fft_welch_demo.png'), 'Resolution', 150);

%% Welch PSD for all windows
segLen = cfg.welchSec * fs;
[~, freqs] = pwelch(zeros(windowSize,1), hann(segLen), segLen*cfg.welchOverlap, cfg.nfft, fs);
keep  = freqs <= cfg.fmax;
freqs = freqs(keep);

nRec = height(segmentedTable);
psdCells = cell(nRec,1);
meta = table();
for i = 1:nRec
    w3 = segmentedTable.Windows{i};
    nW = size(w3,3);
    P  = zeros(nW, numel(freqs), size(w3,2), 'single');
    for j = 1:nW
        p = pwelch(double(w3(:,:,j)), hann(segLen), segLen*cfg.welchOverlap, cfg.nfft, fs);
        P(j,:,:) = p(keep,:);
    end
    psdCells{i} = P;
    m = repmat(segmentedTable(i, {'Subject','Condition','Group','Age','Gender','NumSubtractions'}), nW, 1);
    m.Window = (1:nW)';
    meta = [meta; m]; %#ok<AGROW>
end
PSD = cat(1, psdCells{:});     % windows x freqs x channels (uV^2/Hz)

save(fullfile(cfg.derivedDir, 'psd_windows.mat'), 'PSD', 'meta', 'freqs', 'channels', '-v7.3');
fprintf('PSD: %d windows x %d freqs x %d channels\n', size(PSD,1), size(PSD,2), size(PSD,3));
