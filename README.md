# Thin-Wall Modal Analysis

MATLAB pipeline for sub-pixel edge detection and deviation analysis on thin-wall cylindrical parts using high-speed camera images.

---

## File Overview

| File | Description |
|------|-------------|
| `Main_Modal_identification.m` | **Main pipeline** — run this file |
| `Plot_Edge_Analysis.m` | Visualization: edge masks, deviation curves, gradient/grayscale plots |
| `Plot_Ray_Profile.m` | Visualization: radial ray profiles (grayscale / gradient / radial gradient) |
| `Plot_Modal_Results.m` | Legacy visualization (currently commented out in Main) |

---

## Main Pipeline — `Main_Modal_identification.m`

### Overview

Processes one frame from a BMP image sequence to detect the inner and outer edges of a thin-wall cylindrical part, fit circles to each edge, and compute per-pixel deviations and gradients for downstream modal analysis.

### Parameters to Configure

At the top of the file, set the image folder path:

```matlab
imgFolder = 'F:\...\camera\2026-04-26 195020\';
```

Key tunable parameters (in-line):

| Parameter | Location | Default | Meaning |
|-----------|----------|---------|---------|
| `numInitFrames` | line 7 | `5` | Frames averaged for reference circle |
| `roiMargin` | line 30–31 | `±10 px` | ROI half-width around reference radius |
| `gradNormFactor` | line 59 | `1/8` | Sobel normalization factor |
| `innerEdgeLo/Hi` | line 106–107 | `-3 / +1 px` | Inner circle band limits |
| `outerEdgeLo/Hi` | line 108–109 | `-1 / +3.5 px` | Outer circle band limits |
| `phaseAngles_deg` | line 169 | `0:45:315 + 30°` | Ray directions for `Plot_Ray_Profile` |

### Pipeline Steps

#### STEP 1 — Reference Circle Detection

- Reads the first `numInitFrames` frames
- Detects the dominant dark circle in each frame via `imfindcircles` (Hough transform), searching within 35 %–55 % of the shorter image dimension
- Averages center and radius across frames → `referenceCenter`, `referenceRadius`
- Defines annular ROI: `roiInnerRadius = referenceRadius − 10 px`, `roiOuterRadius = referenceRadius + 10 px`

#### STEP 2 — ROI Cropping & Edge Detection

- Crops a bounding-box sub-image (`subImage`) around the ROI
- Computes Sobel gradients (`Gx`, `Gy`, `gradMag`) with `1/8` normalization
- Runs Canny edge detection on the **full sub-image** (not zero-padded) to avoid artificial boundary edges
- Masks result to the annular ROI → `finalEdges`
- Pre-computes per-pixel phase angle map (`thetaMap`) and radial gradient image (`roiGradRadial`) for later ray profiling

#### STEP 3 — Circle Fitting & Edge Extraction

1. Splits `finalEdges` into inner / outer groups by comparing each pixel's distance to `referenceRadius`
2. Feeds each group into a second `imfindcircles` call (TwoStage, Sensitivity 0.99) to obtain precise fitted circles:
   - `innerCircleCenter`, `innerCircleRadius`
   - `outerCircleCenter`, `outerCircleRadius`
3. Builds non-symmetric band masks around each fitted circle:
   - Inner band: `[innerCircleRadius + innerEdgeLo, innerCircleRadius + innerEdgeHi]`
   - Outer band: `[outerCircleRadius + outerEdgeLo, outerCircleRadius + outerEdgeHi]`
4. Intersects band masks with `finalEdges` → `innerEdgeMask`, `outerEdgeMask`, `roiEdgesMask`
5. For every pixel in each mask, computes (stored as column vectors sorted by order of `find()`):
   - `*EdgeDev` — signed radial deviation from fitted circle (px), positive = outward
   - `*EdgeTheta` — phase angle (°), 0° = right, clockwise
   - `*EdgeGradRad` — radial component of Sobel gradient
   - `*EdgeGray` — raw grayscale intensity

### Output Struct `res`

All results are packed into `res` and passed to visualization functions:

| Field | Type | Description |
|-------|------|-------------|
| `subImage` | 2-D double | Cropped grayscale sub-image |
| `xMin/xMax/yMin/yMax` | scalar | Bounding box in full-image coordinates |
| `referenceCenter` | 1×2 | Hough-averaged circle center (global, col/row) |
| `centerLocal` | 1×2 | Same center in sub-image coordinates (col/row) |
| `referenceRadius` | scalar | Hough-averaged radius (px) |
| `roiInnerRadius` | scalar | ROI inner boundary radius |
| `roiOuterRadius` | scalar | ROI outer boundary radius |
| `roiGray` | 2-D | Grayscale within annular ROI (zero elsewhere) |
| `roiGrad` | 2-D | Gradient magnitude within ROI |
| `roiGradRadial` | 2-D | Radial gradient within ROI |
| `finalEdges` | 2-D logical | Canny edges clipped to ROI |
| `innerCircleCenter` | 1×2 | Fitted inner circle center (sub-image, col/row) |
| `innerCircleRadius` | scalar | Fitted inner circle radius (px) |
| `outerCircleCenter` | 1×2 | Fitted outer circle center |
| `outerCircleRadius` | scalar | Fitted outer circle radius |
| `innerEdgeMask` | 2-D logical | Final inner edge pixels |
| `outerEdgeMask` | 2-D logical | Final outer edge pixels |
| `CircleMask` | 2-D logical | Union of both band masks |
| `roiEdgesMask` | 2-D logical | Union of inner and outer edge masks |
| `innerEdgeDev` | N×1 | Inner edge deviation per pixel (px) |
| `innerEdgeTheta` | N×1 | Inner edge phase angle per pixel (°) |
| `innerEdgeGradRad` | N×1 | Inner edge radial gradient per pixel |
| `innerEdgeGray` | N×1 | Inner edge grayscale per pixel |
| `outerEdgeDev` | M×1 | Outer edge deviation per pixel (px) |
| `outerEdgeTheta` | M×1 | Outer edge phase angle per pixel (°) |
| `outerEdgeGradRad` | M×1 | Outer edge radial gradient per pixel |
| `outerEdgeGray` | M×1 | Outer edge grayscale per pixel |

---

## Visualization Functions

### `Plot_Edge_Analysis(res)`

Produces two figures:

**Figure 1 — Edge Mask Comparison** (3 subplots, linked axes)
- `finalEdges` / `CircleMask` / `roiEdgesMask`, each overlaid with fitted inner (green) and outer (red) circles
- Click legend entries to toggle green/red lines across all three subplots simultaneously

**Figure 2 — Edge Circle Fitting & Deviation Analysis** (3×2 layout)
- Left column: `roiEdgesMask` with fitted circles
- Right top: outer edge deviation vs phase angle (line, sorted by θ)
- Right middle: inner edge deviation vs phase angle
- Right bottom: radial gradient (left axis) + grayscale intensity (right axis, 128 aligned to 0) vs phase angle — inner (green) and outer (red)
- All legend entries across all subplots are cross-linked: clicking any inner/outer entry toggles that group in every subplot

### `Plot_Ray_Profile(res, phaseAngles_deg)`

Plots 1-D radial profiles along specified ray directions:
- Left: ROI grayscale image with ray overlays
- Right top/middle/bottom: grayscale intensity / gradient magnitude / radial gradient along each ray
- Legend click toggles a ray across all four subplots simultaneously

---

## Requirements

- MATLAB R2019b or later
- Image Processing Toolbox (`imfindcircles`, `imgradientxy`, `edge`)

---

## Data

Image sequences are stored in date-labelled subfolders (`4-21` … `4-27`), each containing BMP frames from a high-speed camera.  
Image files are **not tracked by git** (see `.gitignore`).
