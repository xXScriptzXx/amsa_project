# Phase 2 — Frequency-Domain Analysis & Statistical Comparison (M2 + M3)

**Research question:** How does mental arithmetic affect the frequency characteristics of EEG signals?
**Builds on:** [Phase 1](./phase1.md) (4 122 labelled 4 s windows from 36 subjects × 2 conditions).
**Status:** ✅ Completed. Next: classification experiments (M4+, see [PLAN.md](./PLAN.md)).

---

## 1. Summary (one slide)

- Every window was transformed to the frequency domain (FFT) and its **power spectral density** estimated with **Welch's method**. A direct DFT and the FFT agree to 1e-9.
- Power was integrated into four EEG bands (Delta, Theta, Alpha, Beta) per window and channel.
- Rest and arithmetic were compared **per subject** (36 paired observations, 19 channels × 4 bands, FDR-corrected).
- **Main result:** mental arithmetic produces a **widespread, significant drop in Alpha power** (all 19 channels) and a **rise in relative Delta power**. Absolute Theta, Alpha and Beta power are lower during the task. Good vs. Bad counters do **not** differ significantly.

---

## 2. What was achieved

| Milestone | Deliverable | Result |
|---|---|---|
| M2 | Frequency-domain transform | FFT amplitude spectra and DFT↔FFT equivalence check. |
| M2 | PSD (Welch) | 4 122 windows × 91 frequencies (0.5–45 Hz, 0.5 Hz resolution) × 19 channels. |
| M2 | Band features | Absolute (µV²) and relative power for Delta, Theta, Alpha, Beta: 4 122 × 4 × 19. |
| M2 | Grand-average spectra | Rest vs. arithmetic PSD, with per-subject traces. |
| M3 | Statistical comparison | Paired Wilcoxon signed-rank test per band × channel, Benjamini–Hochberg FDR, effect sizes. |
| M3 | Group analysis | Good vs. Bad counters, and correlation with number of subtractions. |

*Nothing in this phase existed before: the earlier repository stopped at segmentation (see Phase 1).*

---

## 3. How — scripts and execution

Run from the project folder in MATLAB, after the Phase 1 scripts.

| # | Script | Output | What it does |
|---|---|---|---|
| 4 | `spectral_analysis.m` | `data/derived/psd_windows.mat`, `results/fft_welch_demo.png` | (a) Demonstrates the **DFT** (direct O(N²) matrix implementation) against **`fft`** on one Hann-windowed window and plots the amplitude spectrum. (b) Computes the **Welch PSD** (`pwelch`) for all windows and channels: 2 s Hann segments, 50 % overlap, 1 000-point FFT (0.5 Hz bins), kept up to 45 Hz. |
| 5 | `band_power.m` | `data/derived/band_features.mat` | Integrates the PSD over each band (rectangle rule). **Relative power** = band power / total power (0.5–30 Hz). |
| 6 | `stats_comparison.m` | `results/band_stats.csv`, `group_effects.csv`, 4 figures | Averages windows per subject and condition (subject = unit of analysis); paired Wilcoxon test per band × channel; Cohen's d<sub>z</sub> effect size; FDR over 76 tests per measure; grand-average PSD; per-subject paired plots; Good-vs-Bad rank-sum test and Spearman correlation with number of subtractions. |

Band definitions (Hz): **Delta 0.5–4**, **Theta 4–8**, **Alpha 8–13**, **Beta 13–30** (the data carry a 30 Hz hardware filter).

---

## 4. Results

### 4.1 DFT = FFT, and what a window looks like in the frequency domain

One 4 s window (channel Fz). The direct DFT and the FFT differ by at most 1.05·10⁻⁹ (numerical precision). The FFT is dramatically cheaper (O(N log N) vs. O(N²)). Welch's method averages several segments to give a smoother, lower-variance PSD than a single FFT.

![Window, FFT amplitude spectrum and Welch PSD](../results/fft_welch_demo.png)

### 4.2 Rest vs. arithmetic spectrum (grand average)

Mean PSD over 19 channels; thick lines = average over 36 subjects, thin lines = individual subjects. The ≈10 Hz **alpha peak is clearly lower during arithmetic**; power above ≈25 Hz is slightly higher. Individual spectra vary substantially between people (thin lines), which motivates the inter-subject normalisation study planned for classification.

![Grand-average PSD](../results/grand_average_psd.png)

### 4.3 Band power per subject (average over 19 channels)

Each grey line is one subject; black = group mean.

![Paired relative band power](../results/paired_relative_power.png)

| Band | Relative power rest | Relative power task | Subjects with ↑ in task | p (Wilcoxon) | Mean abs. power rest → task (µV²) | p (abs.) |
|---|---|---|---|---|---|---|
| Delta (0.5–4 Hz) | 0.439 | 0.498 | 26 / 36 | **0.0006** | 45.2 → 51.4 | 0.35 |
| Theta (4–8 Hz) | 0.137 | 0.144 | 24 / 36 | 0.16 | 12.6 → 11.6 | 0.093 |
| Alpha (8–13 Hz) | 0.292 | 0.225 | 7 / 36 | **0.00009** | 34.1 → 22.9 | **0.00002** |
| Beta (13–30 Hz) | 0.132 | 0.133 | 21 / 36 | 0.69 | 12.3 → 10.8 | **0.00003** |

(p-values uncorrected; channel-averaged summary. Per-channel tests below are FDR-corrected.)

### 4.4 Where on the scalp? Effect size per channel and band

Effect size d<sub>z</sub> of (task − rest) per subject; red = increase, blue = decrease, `*` = significant after FDR correction (q < 0.05).

**Relative power**

![Effect size heat map, relative power](../results/effect_heatmap_relative.png)

**Absolute (log) power**

![Effect size heat map, log absolute power](../results/effect_heatmap_logAbs.png)

Number of channels (out of 19) with a significant change after FDR correction:

| Band | Relative power | Absolute (log) power | Typical effect size d<sub>z</sub> (relative) |
|---|---|---|---|
| Delta | 14 (↑) | 3 | +0.5 |
| Theta | 2 (↑, Fz and F4 only) | 12 (↓, mostly posterior/temporal) | +0.2 |
| Alpha | **19 (↓, all channels)** | 18 (↓) | **−0.6** (up to −0.83 at F4) |
| Beta | 4 (↑, T6, P4, O1, O2) | 12 (↓) | ≈0 |

Strongest relative-power effects (FDR-corrected):

| Band | Channel | Median change | d<sub>z</sub> | q (FDR) |
|---|---|---|---|---|
| Alpha | F4 | −0.046 | −0.83 | 0.0017 |
| Alpha | Fz | −0.049 | −0.78 | 0.0017 |
| Delta | Cz | +0.056 | +0.73 | 0.0017 |
| Alpha | P3 | −0.108 | −0.70 | 0.0017 |
| Alpha | Pz | −0.092 | −0.65 | 0.0017 |
| Delta | Pz | +0.089 | +0.67 | 0.0018 |

Full table (all 152 tests): `results/band_stats.csv`.

### 4.5 Do good and bad counters respond differently?

Task-induced change in (log) band power, compared between Good (n = 26) and Bad (n = 10) counters, and correlated with the number of subtractions performed:

| Band | p (Good vs. Bad) | Spearman ρ (n subtractions) | p (ρ) |
|---|---|---|---|
| Delta | 0.68 | 0.23 | 0.17 |
| Theta | 0.43 | 0.15 | 0.37 |
| Alpha | 0.31 | 0.14 | 0.41 |
| Beta | 0.16 | 0.00 | 0.99 |

No significant relation — with only 10 subjects in the Bad group, power to detect a difference is limited.

---

## 5. Interpretation

1. **Alpha suppression** (≈ −23 % relative, −33 % absolute) is the clearest and most consistent effect: present in every channel, in 29 of 36 subjects. This matches the literature: alpha decreases with increased cognitive load / attention (event-related desynchronisation).
2. **Absolute power is lower during the task in Theta, Alpha and Beta**, while Delta is roughly unchanged. The *relative* Delta increase is therefore mostly a consequence of the other bands dropping, not of a strong absolute Delta increase. Absolute and relative power answer different questions and both should be reported.
3. **Frontal theta increase** (expected from working-memory literature) is only weakly present in relative power (Fz, F4).
4. **Performance does not explain the spectral change** in this sample.

## 6. Limitations

- Rest and task are **separate recordings** — a session effect (fatigue, electrode state) cannot be excluded.
- The data were cleaned with ICA and filtered at 30 Hz by the dataset authors; Gamma is out of scope and residual ocular activity may still contribute to Delta.
- n = 36 subjects (10 Bad counters); effect sizes are moderate.
- Power was averaged over windows per subject; temporal dynamics inside the task are not analysed yet.

## 7. Next steps (Phase 3)

Classification of rest vs. arithmetic with **leave-one-subject-out** validation; compare band-power baselines, normalisation strategies for inter-subject variability, connectivity, CSP / Riemannian methods and wavelet features; add scalp maps. Details in [PLAN.md](./PLAN.md).

## 8. Repository state at the end of Phase 2

```
amsa_project/
  config.m  load_data.m  preprocessing.m  segmentation.m
  spectral_analysis.m  band_power.m  stats_comparison.m
  docs/     PLAN.md  phase1.md  phase2.md
  results/  fft_welch_demo.png  grand_average_psd.png  paired_relative_power.png
            effect_heatmap_relative.png  effect_heatmap_logAbs.png  preprocessing_check.png
            band_stats.csv  group_effects.csv
```
