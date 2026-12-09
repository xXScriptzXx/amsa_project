# Phase 1 — Project Setup & Data Pipeline Foundation (M0 + M1)

**Project:** Frequency-domain analysis of EEG during mental arithmetic
**Research question:** How does mental arithmetic affect the frequency characteristics of EEG signals?
**Dataset:** PhysioNet *EEG During Mental Arithmetic Tasks* (36 subjects, EDF)
**Status:** ✅ Completed. Next: [Phase 2](./phase2.md) (spectral analysis and statistics). Overall roadmap: [PLAN.md](./PLAN.md).

---

## 1. Summary (one slide)

- The raw dataset was unpacked and structured; only the EEG data was extracted from a mixed archive.
- The team's three initial MATLAB scripts (import, filtering, segmentation) were reviewed. They worked in principle but ran only on one machine with a hardcoded path, kept non-EEG channels, and carried no subject or condition labels.
- They were refactored into a reproducible pipeline: **72 recordings → 1 labelled dataset → filtered → 4 122 labelled 4-second windows**, all driven by one configuration file.
- A project plan (`PLAN.md`) defines the analysis, statistics and a set of classification methods to compare, with explicit handling of inter-subject variability.

---

## 2. What was achieved

### M0 — Setup, data and plan

| Deliverable | Result |
|---|---|
| Data unpacked | `data_archived.zip` (182 MB) mixed EEG with unrelated acrobats / handball / accelerometer data. Only the EEG folder was extracted to `data/eeg/` (72 EDF files + `subject-info.csv`, README, RECORDS). |
| Repository hygiene | `.gitignore` excludes raw data, derived `.mat` files, EDFs and the zip (data is reproducible from PhysioNet). |
| Work branch | Work is done on a separate branch off `main`. |
| Status check of existing code | Reviewed the three existing scripts (see §3). |
| Project plan | [PLAN.md](./PLAN.md): pipeline, statistics, 8 families of classification experiments, normalisation strategies, evaluation protocol, milestones. |
| MATLAB environment | MATLAB R2026b with Signal Processing, Statistics & Machine Learning, Wavelet, Deep Learning and Parallel Computing toolboxes. |

### M1 — Import, filtering, segmentation

| Deliverable | Result |
|---|---|
| One consolidated dataset | 72 recordings (36 subjects × 2 conditions) in one table with labels and metadata. |
| Signal cleaning | Detrend + zero-phase 0.5–45 Hz band-pass; 2 s trimmed at both ends. |
| Windowing | 4 s windows, 50 % overlap → **4 122 windows** (3 114 rest, 1 008 task). |
| Reproducibility | Single `config.m`; no machine-specific paths. |

---

## 3. Work that was already in the repository (before this phase)

The repository contained three scripts from the team (two commits, "first files" and "edited and segement.py added"). Their outputs were not committed; they were written for and run on a Linux machine (hardcoded `/home/.../eegmat-1.0.0/...` path).

| Script | What it did | Limitations found |
|---|---|---|
| `load_data.m` | Read all `.edf` files with `edfread`, concatenated each channel's data records, saved one row per file in `combined_dataset.mat`. | Kept **all 22 signals** (also ECG, reference `A2-A1`, annotations); no subject / condition / group columns; hardcoded path. |
| `preprocessing.m` | Interpolated missing values, detrended, applied a 4th-order Chebyshev-I band-pass 0.5–45 Hz (zero-phase, second-order sections); plotted raw vs. filtered. | Filtered non-EEG columns too; edge transients kept; hardcoded path. |
| `segmentation.m` | Cut each channel into non-overlapping 4 s windows (2 000 samples at 500 Hz). | No overlap; windows not linked to subject or condition; hardcoded path. |

These scripts gave us the correct processing design (the filter type, the 4 s window), which we kept. The refactor fixed the limitations above.

---

## 4. How — scripts and execution

All scripts are run from the project folder in MATLAB (or `matlab -batch "<script>"`). Order and purpose:

| # | Script | Input → Output | What it does |
|---|---|---|---|
| – | `config.m` | – | Single source of truth: paths, sampling rate (500 Hz), the 19 EEG channel names, filter (Chebyshev-I, order 4, 0.5 dB ripple, 0.5–45 Hz), trim (2 s), window (4 s, 50 % overlap), PSD and band settings. |
| 1 | `load_data.m` | `data/eeg/*.edf` + `subject-info.csv` → `data/derived/combined_dataset.mat` | Reads each EDF, keeps the 19 EEG channels, parses subject and condition from the filename (`_1` = rest, `_2` = arithmetic), attaches age, gender, number of subtractions, Good/Bad counter group. |
| 2 | `preprocessing.m` | combined → `preprocessed_dataset.mat`, `results/preprocessing_check.png` | Linear interpolation of missing samples, detrend, zero-phase `filtfilt` band-pass, trim 2 s at both ends. |
| 3 | `segmentation.m` | preprocessed → `segmented_dataset.mat` | Sliding 4 s windows (2 s step); keeps subject / condition labels per recording. |

Pipeline run: `load_data → preprocessing → segmentation`.

---

## 5. Results

### 5.1 The dataset (as verified from EDF headers and `subject-info.csv`)

| Property | Value |
|---|---|
| Subjects | 36 (27 female, 9 male); age 16–26, median 17 |
| Recordings | 72 = 36 × (rest `_1`, arithmetic `_2`) |
| Channels | 19 EEG (10-20 system: Fp1 Fp2 F3 F4 F7 F8 T3 T4 C3 C4 T5 T6 P3 P4 O1 O2 Fz Cz Pz), linked-ear reference |
| Sampling rate | 500 Hz |
| Rest duration | 80–188 s (mean 179 s) — Subject31 has only 80 s |
| Task duration | 62 s (all subjects) |
| Counting performance | 26 *Good* / 10 *Bad* counters according to `subject-info.csv` (README text says 24 / 12 — discrepancy noted, CSV used) |
| Dataset preprocessing (by authors) | ICA artifact removal, 50 Hz notch, 30 Hz hardware filter → content above ≈30 Hz is not reliable, so Beta is limited to 13–30 Hz |

### 5.2 Data volume after segmentation

| Condition | Recordings | 4 s windows (50 % overlap) |
|---|---|---|
| Rest | 36 | 3 114 |
| Arithmetic | 36 | 1 008 |
| **Total** | **72** | **4 122** |

Rest has ≈3× more windows than task because the rest recordings are ≈3× longer. This matters for classification (class balance) but not for the paired subject-level statistics in Phase 2.

### 5.3 Filtering check

Raw (blue) vs. filtered (red) signal of channel Fz, 5-second excerpt: the band-pass removes slow drift and high-frequency content while preserving the amplitude and shape of the EEG.

![Raw vs filtered EEG, Fz](../results/preprocessing_check.png)

---

## 6. Findings that shape the next phases

1. **Only subject-level statistics are valid.** Windows from the same subject are strongly correlated; Phase 2 therefore averages windows per subject and condition (n = 36 pairs).
2. **Rest and task are separate recordings.** A session effect cannot be fully excluded — listed as a limitation.
3. **Inter-subject variability** (amplitude, individual alpha peak) is a known risk for classification; the plan includes normalisation strategies (relative power, per-subject z-score, rest-baseline normalisation, individual alpha frequency) to test later.
4. **Class imbalance** (3 : 1 windows) must be handled when classifying.

---

## 7. Repository state at the end of Phase 1

```
amsa_project/
  config.m  load_data.m  preprocessing.m  segmentation.m
  docs/        PLAN.md  phase1.md  phase2.md
  results/     preprocessing_check.png
  data/        (git-ignored: eeg/ and derived/)
```
