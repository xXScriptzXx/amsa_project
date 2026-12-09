# EEG During Mental Arithmetic — Analysis & Classification Plan

**Research question:** How does mental arithmetic affect the frequency characteristics of EEG?
**Dataset:** PhysioNet *EEG During Mental Arithmetic Tasks* (Zyma et al.), 36 subjects, EDF.
**Goal:** (1) quantify rest-vs-task spectral differences; (2) test several reasonable ways to *classify* rest (`_1`) vs. task (`_2`) and compare them — with honest, subject-independent evaluation.

---

## 1. What we have (status check)

| Item | State |
|---|---|
| `load_data.m` | Reads all EDFs into one table (`combined_dataset.mat`). Hardcoded Linux path. Keeps **all** 22 signals (incl. ECG, A2-A1, annotations) — must be restricted to the 19 EEG channels. No subject/condition columns. |
| `preprocessing.m` | detrend + Chebyshev-I band-pass 0.5–45 Hz (`filtfilt`, SOS). Fine. Same hardcoded path, applies to non-EEG columns too. |
| `segmentation.m` | Non-overlapping 4 s windows (2000 samples @ 500 Hz). No overlap, no condition labels, no subject IDs. |
| Pipeline code | **M1–M3 done.** Run from the project folder: `load_data; preprocessing; segmentation; spectral_analysis; band_power; stats_comparison` (shared settings in `config.m`, derived data in `data/derived/`, figures/tables in `results/`). |
| Missing | Classification (M4+), normalisation ablation, extended features. |
| Data | Extracted to `data/eeg/` (git-ignored): 72 EDFs (`SubjectXX_1/2`), `subject-info.csv`, README. The zip also contains unrelated acrobats/handball/accelerometer data — ignored. |
| Git | Branch `eeg-analysis-plan` (off `main`). `data/`, `*.mat`, `*.edf`, zip are git-ignored. |

### Verified data facts (from EDF headers)
- fs = **500 Hz**, 22 signals: 19 EEG (Fp1 Fp2 F3 F4 F7 F8 T3 T4 C3 C4 T5 T6 P3 P4 O1 O2 Fz Cz Pz), `A2-A1` (reference), `ECG`, plus `EDF Annotations`.
- `_1` (rest) ≈ **170–182 s**; `_2` (task) ≈ **62 s** → classes are imbalanced in window count (~3:1) unless we trim rest to the same duration.
- Labels: `_1` = background (before), `_2` = during arithmetic. `subject-info.csv`: age, gender, #subtractions, `Count quality` (G=1 / B=0; the README text says 24 G / 12 B, but the CSV actually contains **26 G / 10 B** — we use the CSV).

### Caveats from the dataset README (important for the method)
- Recordings are already **ICA-artifact-cleaned**, “artifact-free”, with a hardware **notch at 50 Hz** and a **30 Hz filter** (README says “high-pass 30 Hz”, almost certainly a *low-pass*). → content above ~30 Hz is unreliable; keep Beta ≤ 30 Hz and treat Gamma as out of scope. Our 0.5–45 Hz band-pass is therefore harmless but 30–45 Hz should not be interpreted.
- Referenced to linked ears (A1/A2); rest and task are **separate recordings** (different sessions/time) → a rest-vs-task difference can partly be a recording-session/drift effect, not only cognition. Mention as a limitation.
- Only 36 subjects → **subject-level** splits are mandatory (windows from the same subject are highly correlated; random window splits leak and give inflated, meaningless accuracy).

---

## 2. Environment setup

### Repo hygiene tasks (first commits)
- Add `config.m` (single `dataDir`, `fs`, channel list, band edges, window params) and use it in all scripts instead of the hardcoded `/home/sakops/...` path.
- Output goes to `data/derived/` (ignored) and figures/tables to `results/` (tracked).

---

## 3. Pipeline (core, matches the project outline)

1. **Import/consolidate** — one table, row per (subject, condition): `Subject`, `Condition` (rest/task), `Group` (G/B), `Age`, `Gender`, `nSubtractions`, 19 EEG channel cell columns. Drop ECG/annotations/`A2-A1`.
2. **Filter & segment** — detrend, 0.5–45 Hz Chebyshev-I (current), optional 50 Hz notch check; 4 s windows (and test 2 s/8 s), **50 % overlap**; trim first/last ~2 s (onset transients); reject windows by amplitude/kurtosis thresholds (data is already clean — expect few). Keep `subject`, `condition`, `window index` for every window.
3. **Frequency domain** — FFT (Hann window, one-sided) per window; **Welch PSD** (`pwelch`, 2 s Hann, 50 % overlap, nfft 1024) per window and also per whole recording; demonstrate DFT = FFT equivalence on one example.
4. **Band power** — absolute and **relative** power via `bandpower`/trapz: Delta 0.5–4, Theta 4–8, Alpha 8–13, Beta 13–30 Hz (+ optionally Alpha1/Alpha2, Beta1/Beta2).
5. **Comparative analysis** — paired per-subject rest vs. task (see §4).

---

## 4. Statistical analysis (answers the research question)

- Unit of analysis: **subject** (average windows per subject/condition per channel) → 36 paired observations. Never treat windows as independent.
- Per band × channel: paired **Wilcoxon signed-rank** (and paired t-test as check), effect size (Cohen’s d_z / rank-biserial), **FDR (Benjamini–Hochberg)** across 19 ch × 4 bands.
- Log-transform power (`log10`) before parametric tests; report **dB change** `10·log10(P_task / P_rest)`.
- Topographic views: channel × band heatmaps and 10-20 scalp maps of the effect size (hand-coded electrode coordinates or `topoplot`-like scatter).
- Regional aggregates: frontal (Fp1 Fp2 F3 F4 F7 F8 Fz), central (C3 C4 Cz), temporal (T3 T4 T5 T6), parietal (P3 P4 Pz), occipital (O1 O2) and left/right asymmetry.
- Group effect: **Good vs. Bad counters** — mixed model / 2-way (condition × group) on band power; correlation of Δ-power with `Number of subtractions` (Spearman).
- Hypotheses from literature: ↑ frontal **theta** (and midline theta), ↓ **alpha** (esp. parietal/occipital), possible ↑ beta; delta-related changes mostly artefact-free here.

---

## 5. Handling inter-subject variability (core EEG nuance)

EEG amplitude, individual alpha peak, and spectral shape differ strongly between people (skull thickness, electrode impedance, age). This can make a classifier learn “who” instead of “rest vs. task”. Mitigations to test explicitly (each is a pipeline switch, compared in ablation):

| # | Technique | Description |
|---|---|---|
| N0 | None | Baseline for reference (expected to be worst / most subject-dependent). |
| N1 | **Relative band power** | band / total (0.5–30 Hz) — removes overall amplitude scale. |
| N2 | **log-power** | Gaussianises power, makes multiplicative subject gain additive. |
| N3 | **Per-subject z-score** | z-score features within each subject across *both* conditions (uses all of a subject’s data; unsupervised, no labels → legitimate at test time if both recordings are available, otherwise use rest only). |
| N4 | **Rest-baseline normalisation** | feature_task − feature_rest (or ratio / dB change) per subject. Strong, matches the “before vs. during” design; changes problem into “is this change present?”. Needs the subject’s rest recording at test time. |
| N5 | **Individual alpha frequency (IAF)** | Detect each subject’s alpha peak (8–13 Hz) from rest PSD and define subject-specific theta/alpha/beta bands relative to IAF (Klimesch). |
| N6 | **1/f (aperiodic) removal** | Fit/subtract the aperiodic 1/f component (FOOOF-style) to separate periodic peaks from broadband offset/slope. |
| N7 | **Riemannian re-centring / Euclidean alignment** | Per-subject whitening of covariance matrices so all subjects’ mean covariance is identity (for covariance-based models, §6-D). |
| N8 | **Domain adaptation** | CORAL / feature standardisation per subject; optional adaptive batch norm for CNN. |

---

## 6. Classification experiments (rest vs. arithmetic; optional: good vs. bad counter)

All models evaluated with **Leave-One-Subject-Out (LOSO)** CV (36 folds) — or grouped 6-fold with subjects as groups. Report **balanced accuracy**, ROC-AUC, F1 and confusion matrices; aggregate per-subject votes (window → subject-level decision, majority/mean probability) in addition to window-level accuracy. Balance classes by trimming rest to ~60 s or by class weights. **Fit all normalisation / feature selection / scaler inside the training folds only** (no leakage).

### A. Classical spectral-feature baselines (start here)
- A1. 4 band powers × 19 ch (76 feats), abs vs. relative vs. log-relative.
- A2. + ratios: theta/beta, theta/alpha, alpha/beta, (theta+alpha)/beta; spectral edge frequency (SEF50/90), spectral entropy, spectral centroid, peak alpha frequency & power.
- A3. Finer-grained: PSD in 1 Hz bins from 1–30 Hz per channel (570 feats) → PCA/PLS.
- A4. Models: logistic regression (L1/L2), linear SVM, RBF-SVM, LDA/shrinkage-LDA, random forest, gradient boosting (XGBoost/`fitcensemble`), k-NN. Prefer linear/regularised models given N=36.
- A5. Feature selection: ANOVA/mRMR inside folds, L1, recursive feature elimination; look at which channel/band survives (interpretability).

### B. Non-spectral / time-domain features (complementary)
- Hjorth parameters (activity, mobility, complexity), statistical moments, zero-crossing rate.
- Nonlinear: sample / permutation / spectral entropy, Higuchi & Katz fractal dimension, Hurst exponent, Lempel-Ziv complexity, DFA.
- Compare against spectral-only and combined.

### C. Connectivity / network features
- Magnitude-squared **coherence**, imaginary coherence, **PLV / PLI / wPLI** per band between channel pairs (19·18/2 = 171 pairs × 4 bands), reduced to graph metrics (strength, clustering, global efficiency) or regional means.
- Interhemispheric and fronto-parietal coupling (theta/alpha) — known to change under working-memory load.

### D. Spatial / covariance methods (state-of-the-art for small EEG data)
- **CSP** (one-vs-rest per band; filter bank CSP, FBCSP) → log-variance → LDA.
- **Riemannian geometry:** covariance matrix per window (per band optional) → tangent-space projection → logistic regression/SVM; or MDM (minimum distance to mean). Combine with N7 re-centring to address inter-subject shift.
- Requires MATLAB code written by us (`cov`, matrix log/`sqrtm`) — straightforward.

### E. Time-frequency / wavelet
- STFT spectrogram and CWT (Morlet) → band-wise energy/time-statistics; wavelet packet energy & entropy (Wavelet Toolbox, db4/sym). Checks whether temporal dynamics (burstiness) beyond stationary PSD help.
- Multitaper PSD (`pmtm`) as a lower-variance alternative to Welch; compare Welch vs. multitaper features.

### F. Deep learning (only if time; N=36 is small → heavy regularisation, augmentation)
- Input: 19 × 2000 windows, or spectrogram images. Models: **EEGNet** (compact CNN), ShallowConvNet, small 1D-CNN on PSD vector, MLP on band-power. Augmentation: sliding window with overlap, Gaussian noise, channel dropout, amplitude scaling, time shift. LOSO is expensive → use ~6 grouped folds.
- Expect them to match, not clearly beat, A/D at this sample size; report honestly.

### G. Hyper-parameters / design-choice sweeps (cheap, informative)
- Window length (1, 2, 4, 8 s) × overlap (0, 50 %, 75 %).
- Filter band (0.5–30 vs. 1–40 vs. 0.5–45), CAR (common average re-reference) vs. linked-ears reference.
- Channel subsets: all 19, frontal-only, fronto-parietal, single best channel (Fz/Pz) → “how few electrodes are enough?”.
- Welch segment length / nfft; band definitions (fixed vs. IAF-based).

### H. Additional label tasks
- Good vs. bad counters from task-condition features (and from rest-condition features → does resting EEG predict performance?). Regression of `Number of subtractions` (ridge / PLS) with LOSO.
- Subject-identification sanity check: train a classifier to predict **subject ID** from windows — shows how strong the inter-subject fingerprint is and why LOSO matters.

### Evaluation protocol / pitfalls checklist
- [ ] Subject-wise splits only; report both window-level and subject-level metrics.
- [ ] Scalers, normalisers, feature selection, PCA fit on training subjects only.
- [ ] Balanced classes (3:1 window imbalance) — trim rest or weight.
- [ ] Nested CV (inner grouped CV) for hyper-parameters.
- [ ] Permutation test (shuffle condition labels within subject) to get a chance-level distribution.
- [ ] Compare to trivial baselines (majority class, single-feature alpha-power threshold).
- [ ] Note rest/task are separate recordings → possible session confound; test a “control” of rest first-half vs. second-half (should be ≈ chance).
- [ ] Fix random seeds; save fold assignments.

---

## 7. Proposed repository layout

```
amsa_project/
  docs/                    % PLAN.md, phase1.md, phase2.md (progress reports)
  config.m                 % paths, fs, bands, window params
  load_data.m              % -> data/derived/combined_dataset.mat (+ metadata)
  preprocessing.m          % -> preprocessed_dataset.mat
  segmentation.m           % -> segmented_dataset.mat (overlap, labels)
  spectral_analysis.m      % FFT/DFT demo + Welch PSD
  band_power.m             % band features
  stats_comparison.m       % paired tests, FDR, figures
  features/*.m             % hjorth, entropy, connectivity, csp, riemann
  classify_*.m             % LOSO experiments (A–H)
  results/                 % figures + tables (tracked)
  data/                    % ignored
```

## 8. Milestones

| # | Milestone | Output |
|---|---|---|
| M0 | Env + data (this branch): data unpacked, ignore rules, plan | ✅ done (MATLAB install pending user) |
| M1 | Refactor loader/preproc/segmentation with `config.m`, metadata, 19 EEG ch only, overlap | ✅ 72 recordings, 4122 windows (rest 3114 / task 1008; Subject31 rest is only 80 s) |
| M2 | FFT/DFT + Welch PSD, band power, grand-average spectra rest vs. task | ✅ `results/grand_average_psd.png`, `fft_welch_demo.png` (DFT = FFT to 1e-9) |
| M3 | Statistics (paired, FDR, topographies, group effect) | ✅ `results/band_stats.csv`, heatmaps; no group effect (see below). Scalp maps still TODO |
| M4 | Classification baselines A + normalisation ablation N0–N8 under LOSO | results table |
| M5 | Extended methods B–E (+F if time), design sweeps G, tasks H | comparison table |
| M6 | Report/presentation: methods, limitations (separate sessions, 30 Hz filter, N=36), conclusions | final deliverable |

## 9. Expected deliverables / key figures
1. Grand-average PSD (log scale) rest vs. task, with shaded band regions and per-subject traces.
2. Band × channel heat-map of effect sizes + scalp maps (theta ↑ frontal, alpha ↓ posterior expected).
3. Violin/paired-line plots of Δ band power per subject.
4. Classification comparison: normalisation × feature set × model (balanced accuracy, LOSO), incl. permutation null.
5. Feature-importance / channel-importance map for the best interpretable model.

## 10. Findings so far (M3, subject-level, 36 paired subjects, FDR over 19 ch x 4 bands)
- **Alpha (relative) decreases** during arithmetic in all 19 channels (d_z about -0.5 to -0.8, strongest frontal F4/Fz/F3 and parietal P3/Pz).
- **Delta (relative) increases** in most channels (d_z about +0.5 to +0.7, central/parietal/occipital strongest).
- Theta: small increase, significant only at Fz and F4. Beta: weak, mixed; significant increase only at T6, P4, O1, O2.
- Good vs. bad counters: no significant group difference in the task-induced change, and no correlation with the number of subtractions (all p > 0.15).
- Caveat: rest and task are separate recordings, so a session effect cannot be excluded; delta increase may partly reflect this or residual ocular activity despite ICA.

