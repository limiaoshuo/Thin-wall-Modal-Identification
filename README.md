# Thin-Wall Modal Identification

MATLAB pipeline for full-field modal analysis of thin-wall cylindrical parts using high-speed camera images. The method extracts radial displacement time series from image sequences via optical flow and identifies circumferential mode shapes (K = 0, 1, 2, …) using polar beamforming with adaptive phase optimization.

---

## Repository Structure

```
.
├── @ModalAnalysis/                  # MATLAB class (edge detection & batch extraction)
│   ├── ModalAnalysis.m              # Class definition (properties + method signatures)
│   ├── run.m                        # Single-frame pipeline entry point
│   ├── runFrame.m                   # Re-run on arbitrary frames (multi-frame comparison)
│   ├── runBatch.m                   # Batch gray-scale time-series extraction (all frames)
│   ├── step1_detectReference.m      # Hough-based reference circle detection
│   ├── step2_extractEdges.m         # ROI cropping, Sobel gradient, Canny edge detection
│   ├── step3_fitCircles.m           # K-Means inner/outer separation, circle fitting
│   ├── plotOverview.m               # ROI + edge overlay overview figure
│   ├── plotRayProfile.m             # Radial ray profile (gray / grad / radial grad)
│   ├── plotEdgeAnalysis.m           # Edge mask & deviation analysis figures
│   ├── plotRayTimeSeries.m          # Per-pixel time series & spectrum along a ray
│   ├── plotMultiFrame.m             # Multi-frame comparison visualization
│   ├── getFileList.m                # Sorted BMP file list helper
│   ├── readFrame.m                  # Single-frame read helper
│   ├── toggleRay.m                  # Legend click callback (ray plots)
│   └── toggleSeries.m              # Legend click callback (series plots)
│
├── Main_Modal_identification.m      # Main script — run this to process a dataset
├── Polar_Beamforming.m              # Optical flow + polar beamforming modal analysis
├── saveMAData.m                     # Export ModalAnalysis object to plain .mat struct
└── .gitignore
```

---

## Quick Start

### Step 1 — Edge detection & time-series extraction

Edit the image folder path in `Main_Modal_identification.m`, then run:

```matlab
ma = ModalAnalysis('path/to/bmp/images/');
ma.run();           % detect reference circle, extract edges for frame 1
ma.runBatch();      % extract gray-scale time series for all frames
saveMAData(ma, 'ma_data.mat');
```

Key tunable parameters (set before `run()`):

| Parameter | Default | Meaning |
|-----------|---------|---------|
| `ma.numInitFrames` | `5` | Frames averaged for reference circle |
| `ma.min_pixels` | `400` | Connected-component area threshold for noise removal |
| `ma.Fs` | `6000` | Camera frame rate (Hz) |

### Step 2 — Polar beamforming modal analysis

Open `Polar_Beamforming.m` and run section by section:

| Section | Output |
|---------|--------|
| **Step 1** | Intensity matrix `It` (detrended); time-domain & spectrum check (3×2 subplots) |
| **Step 2** | Radial gradient `G_rad`; outlier-replaced `1/G_rad` vs phase angle |
| **Step 3** | Radial displacement `u_rad = -It / G_rad` (optical flow); pixel-level check |
| **Step 4.1** | Preview: polar filter shape + spectrum for each mode order at a fixed `theta0` |
| **Step 4.2** | Adaptive `theta0` optimization per mode order (peak in user-specified frequency band) |
| **Step 5** | Final modal time signals `z(K,t)` and amplitude spectra `|Z(K,f)|` |

---

## Pipeline Details

### ModalAnalysis Class

**`run()`** executes three internal steps on the first (reference) frame:

1. **Reference circle detection** — averages Hough circle fits over `numInitFrames` frames to obtain a stable center and radius; defines inner/outer ROI boundaries (±10 px around the reference radius).
2. **Edge extraction** — crops a bounding-box sub-image, computes Sobel gradients, runs Canny edge detection inside the annular ROI, and builds a radial gradient image (`Gradial = Gx·cosφ + Gy·sinφ`).
3. **Circle fitting** — separates inner and outer edge pixels via 1-D K-Means on radial distance, fits a circle to each group, and stores per-pixel phase angle, radial deviation, grayscale, and gradient in `inner`, `outer`, and `dual` (union) structs.

**`runBatch()`** uses the `dual` edge mask from `run()` as a fixed spatial template and reads every BMP frame to build the gray-scale time-series matrix `batch_grayTS` (nPixels × nFrames), sorted in ascending phase angle order.

### Polar Beamforming

The optical flow constraint `I_t + G_rad · u_rad = 0` converts intensity change to radial displacement:

```
u_rad(θ, t) = -I_t(θ, t) / G_rad(θ)
```

The K-th circumferential mode coordinate is extracted by spatial projection:

```
z_K(t) = w̃_K(θ₀)ᵀ · U_rad
```

where `w̃_K(θ₀) = cos(K·θ − θ₀) / ‖cos(K·θ − θ₀)‖₂`.

**Adaptive phase optimization (Step 4.2):** For each mode order K, `θ₀` is swept over `[0, π/K)` (exploiting the periodicity of the K-petal pattern). The optimal `θ₀` maximizes the spectral peak amplitude within a user-specified frequency band, isolating the true modal axis from structural asymmetry or off-axis excitation.

---

## Requirements

- MATLAB R2020b or later  
- Image Processing Toolbox (`imfindcircles`, `imgradientxy`, `edge`, `bwareaopen`)

---

## Data

BMP image sequences are stored in date-labelled subfolders and are **not tracked by git** (excluded via `.gitignore`). The exported `ma_data.mat` is also excluded.
