% Step 5: subject-level rest vs. task comparison of band power (paired tests, FDR, figures).
clear; close all; clc;
cfg = config();
load(fullfile(cfg.derivedDir, 'band_features.mat'), 'absPower', 'relPower', 'meta', 'bandNames', 'channels');
load(fullfile(cfg.derivedDir, 'psd_windows.mat'), 'PSD', 'freqs');

subjects = unique(meta.Subject, 'stable');
condNames = categorical(["rest","task"]);
nS = numel(subjects); nB = numel(bandNames); nC = numel(channels);

% subject x condition means over windows (subject = unit of analysis)
logAbs = nan(nS, 2, nB, nC); rel = nan(nS, 2, nB, nC); psdMean = nan(nS, 2, numel(freqs), nC);
grp = strings(nS,1); nSub = nan(nS,1);
for s = 1:nS
    for c = 1:2
        idx = meta.Subject == subjects(s) & meta.Condition == condNames(c);
        logAbs(s,c,:,:)   = log10(mean(absPower(idx,:,:), 1));
        rel(s,c,:,:)      = mean(relPower(idx,:,:), 1);
        psdMean(s,c,:,:)  = mean(PSD(idx,:,:), 1);
    end
    r = find(meta.Subject == subjects(s), 1);
    grp(s) = string(meta.Group(r)); nSub(s) = meta.NumSubtractions(r);
end

%% paired tests per band x channel
measures = {'logAbs', logAbs; 'relative', rel};
rows = table();
for m = 1:size(measures,1)
    D = squeeze(measures{m,2}(:,2,:,:) - measures{m,2}(:,1,:,:));   % subjects x bands x channels (task - rest)
    p = nan(nB,nC); dz = nan(nB,nC); med = nan(nB,nC);
    for b = 1:nB
        for c = 1:nC
            d = D(:,b,c);
            p(b,c)   = signrank(d);
            dz(b,c)  = mean(d) / std(d);
            med(b,c) = median(d);
        end
    end
    q = reshape(bhFdr(p(:)), nB, nC);
    [B, C] = ndgrid(1:nB, 1:nC);
    bn = string(bandNames(:)); ch = string(channels(:));
    rows = [rows; table(repmat(string(measures{m,1}), nB*nC, 1), bn(B(:)), ch(C(:)), ...
        med(:), dz(:), p(:), q(:), 'VariableNames', {'Measure','Band','Channel','MedianDiff','Cohen_dz','p','q_FDR'})]; %#ok<AGROW>

    fig = figure('Visible','off','Position',[100 100 1000 300]);
    imagesc(dz); colormap(redblue()); clim([-1.5 1.5]); colorbar;
    set(gca,'XTick',1:nC,'XTickLabel',channels,'YTick',1:nB,'YTickLabel',bandNames);
    for b = 1:nB, for c = 1:nC
        if q(b,c) < 0.05, text(c,b,'*','HorizontalAlignment','center','FontSize',14); end
    end, end
    title(sprintf("Effect size d_z (task - rest), %s power; * = FDR q<0.05", measures{m,1}));
    exportgraphics(fig, fullfile(cfg.resultsDir, "effect_heatmap_" + measures{m,1} + ".png"), 'Resolution', 150);
    close(fig);
end
writetable(rows, fullfile(cfg.resultsDir, 'band_stats.csv'));
disp(sortrows(rows(rows.Measure=="relative" & rows.q_FDR<0.05, :), 'p'));

%% grand-average PSD
fig = figure('Visible','off','Position',[100 100 900 500]);
g = squeeze(mean(psdMean, 4));     % subjects x cond x freq
cols = [0.1 0.4 0.8; 0.85 0.2 0.2];
hold on;
for c = 1:2
    for s = 1:nS, plot(freqs, squeeze(g(s,c,:)), 'Color', [cols(c,:) 0.12]); end
end
for c = 1:2, h(c) = plot(freqs, squeeze(mean(g(:,c,:),1)), 'Color', cols(c,:), 'LineWidth', 2.5); end
set(gca,'YScale','log'); grid on; xlim([0.5 40]);
for b = 1:nB, xline(cfg.bands(b,1), '--k', bandNames{b}, 'LabelVerticalAlignment','bottom'); end
xlabel('Frequency (Hz)'); ylabel('PSD (\muV^2/Hz), mean over channels'); legend(h, {'Rest','Arithmetic'});
title('Grand-average Welch PSD (thin = subjects)');
exportgraphics(fig, fullfile(cfg.resultsDir, 'grand_average_psd.png'), 'Resolution', 150); close(fig);

%% per-subject paired changes, channel-averaged relative power
fig = figure('Visible','off','Position',[100 100 1000 300]);
for b = 1:nB
    subplot(1,nB,b);
    v = squeeze(mean(rel(:,:,b,:), 4));
    plot([1 2], v', '-o', 'Color', [0.5 0.5 0.5]); hold on;
    plot([1 2], mean(v,1), '-sk', 'LineWidth', 2.5, 'MarkerFaceColor','k');
    set(gca,'XTick',[1 2],'XTickLabel',{'Rest','Task'}); xlim([0.5 2.5]);
    title(sprintf('%s (p=%.3g)', bandNames{b}, signrank(v(:,1), v(:,2)))); grid on;
end
sgtitle('Relative band power per subject (mean over 19 channels)');
exportgraphics(fig, fullfile(cfg.resultsDir, 'paired_relative_power.png'), 'Resolution', 150); close(fig);

%% good vs. bad counters: does the task-induced change differ by group / track performance?
dGlobal = squeeze(mean(logAbs(:,2,:,:) - logAbs(:,1,:,:), 4));    % subjects x bands
grpRows = table();
for b = 1:nB
    pG = ranksum(dGlobal(grp=="G",b), dGlobal(grp=="B",b));
    [rho, pr] = corr(dGlobal(:,b), nSub, 'Type', 'Spearman');
    grpRows = [grpRows; table(string(bandNames{b}), pG, rho, pr, 'VariableNames', {'Band','p_G_vs_B','rho_nSubtractions','p_rho'})]; %#ok<AGROW>
end
disp(grpRows);
writetable(grpRows, fullfile(cfg.resultsDir, 'group_effects.csv'));

function q = bhFdr(p)
% Benjamini-Hochberg adjusted p-values
[ps, ord] = sort(p); n = numel(p);
qs = min(1, cummin(ps(:) .* n ./ (1:n)', 'reverse'));
q = zeros(size(p)); q(ord) = qs;
end

function cm = redblue()
n = 128; up = linspace(0,1,n)';
cm = [[up, up, ones(n,1)]; [ones(n,1), flipud(up), flipud(up)]];
end
