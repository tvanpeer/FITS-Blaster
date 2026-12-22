# Testing FITS Blaster

How FITS Blaster is tested, what each kind of test checks, and — most
importantly — **what the person running the tests has to do**. Automatic checks
can only catch what they were written to look for; several steps below rely on
a human looking at the app.

> **Rule of thumb:** a green test run means "nothing we thought of broke". It
> does not mean the release is good. The manual checks marked **👤 YOU** are
> part of the test, not optional extras.

---

## Overview

| Layer | What it checks | How to run | Status |
|---|---|---|---|
| Unit and integration tests | Metrics, scoring, FITS reading, stretch clips, GPU vs CPU — on synthetic data | Xcode ⌘U | Exists (223 tests) |
| Benchmarks | Load and measure speed on real data | `scripts/run-benchmark.sh` | Exists |
| PixInsight comparison | Our metrics vs PixInsight SubframeSelector | `scripts/compare.py` | Exists |
| **VM smoke test** | The real DMG on macOS 15, 26, 27 and the 27 beta: install, signing, launch, CLI, rendering, metrics | `scripts/vm-test-all.sh`, `scripts/vm-smoke.sh` | **New** |
| **Rendering tests on real data** | Colour and brightness of rendered frames | `scripts/run-render-tests.sh` | **New** |
| **Metric baselines** | Metrics don't change between versions unless we mean them to | `scripts/metric-baselines.py` | **New** |
| **CLI `--render`** (beta builds only) | Rendering of the shipped binary in the VMs, without the GUI | Part of `scripts/vm-smoke.sh` | **New** |
| **SwiftLint** | Style and code rules, including the `CLAUDE.md` rules a pattern can check | `scripts/lint.sh` | **New** (2026-11-05) |

---

## 1. Unit and integration tests

**Run:** in Xcode, ⌘U (scheme *FITS Blaster*). Or from Terminal:

```
xcodebuild test -project "FITS Blaster.xcodeproj" -scheme "FITS Blaster" -destination "platform=macOS"
```

**What they cover:** star detection, FWHM, eccentricity, SNR, scoring,
auto-flag, export, sorting, navigation, FITS reading, the GPU stretch and the
per-folder stretch clips (`ClipNormalisationTests`). They use synthetic images
(planted stars, noise, gradients), so they are fast and need no test data.

**What they do not cover:** what real frames look like on screen, and how the
app behaves on other macOS versions.

👤 **YOU:**
- Run them before every commit that touches app code. All must pass.
- If a test fails, find out why before changing the test. Change a test only
  when the behaviour change is intended, and say so in the commit message.

---

## 2. VM smoke test (`scripts/vm-smoke.sh`)

Tests a build the way a user gets it, on the macOS versions we can't run on
this Mac. It automates the steps done by hand on 2026-10-13 (which led to the
colour-cast bug). The launch crash in build 199 could only be reproduced in a
clean VM, not on this Mac.

### What it checks automatically

| Check | Passes when |
|---|---|
| Checksum (with `--tag`) | The downloaded DMG matches the GitHub release |
| Desktop login | The VM user is logged in at the desktop (needed to launch the app) |
| Install | The DMG mounts and contains an app, which is copied to `/Applications` |
| Code signature | `codesign --verify --deep --strict` succeeds |
| Notarisation | Gatekeeper reports *Notarized Developer ID* (skipped with `--dev-build`) |
| Bundle contents | Sparkle and both Quick Look extensions are included |
| Launch | The app is still running 30 s after launch (`--wait` to change) |
| Crash reports | No new FITS Blaster crash report appeared |
| Log | No uncaught exception or constraint loop (the build 199 crash) |
| Log faults | Fault-level messages are reported as **WARN** for you to judge |
| CLI `--help` | Prints usage and exits 0 |
| CLI, no filter | Exits 0 and writes one CSV row per sample frame |
| CLI, filtered | `-f 1.5 -e 0.5 -p 0.5` exits 0 and keeps at least one frame |
| Render (beta builds) | `--render` writes a PNG and a background for every frame; **SKIP** for stable builds, which don't have it |
| Render: metrics | The metrics CSV with `--render` is identical to the one without |
| Render: colour | Every colour frame got a colour render |
| Render: typical frame | Background R, G, B within 4 of each other and each within 63 ± 6 — the same limits as the [rendering tests](#4-rendering-tests-on-real-data-scriptsrun-render-testssh) |
| Quick Look registered | After the app was opened, `pluginkit -m -i` finds both extensions (preview and thumbnail). Being in the bundle isn't enough: with a too-high minimum macOS they are ignored (CODE_AUDIT §5.1) |
| Quick Look thumbnail | `qlmanage -x -t` (through the Quick Look server, like Finder) makes a thumbnail of the first sample frame; the PNG comes back in `out/quicklook/` |
| Metric baselines (with `--tart`) | The sample set's metrics and filter result match `tests/baselines/` (section 5) — also on macOS 15 and 26 |

### What it cannot check

- **Anything you see in the app.** It cannot take screenshots in the VM (macOS
  blocks screen capture over SSH). Layout, missing controls, a blank window —
  all invisible to the script. For beta builds it does bring back the rendered
  frames as PNGs (see [section 6](#6-cli---render-beta-builds-only)), but
  someone has to look at them.
- **Interaction.** It doesn't open folders in the GUI, click, flag, reject or
  export.
- **Metric values.** It checks the CSV has the right shape, not that the
  numbers are right (that comes with metric baselines).
- **Updates.** It doesn't test Sparkle update checks.

### Support levels

Which macOS versions get which tests (decided 2026-10-14). Each level has a
Tart base VM (see [VMs](#vms)); every test runs on a fresh clone of it.

| Level | macOS | Base VM | Tests |
|---|---|---|---|
| **Fully tested** | Newest 27 release (27.3.1 on 2026-12-22) | `fb-27` | Automatic smoke test, metric baselines, render check **and** 👤 the manual checks below |
| **Fully tested** | Current 27 beta or RC; between betas the newest release (27.4 beta on 2026-12-16) | `fb-27-beta` | Same |
| **Automatically tested** | Latest 26 release | `fb-26` | Automatic smoke test, metric baselines, render check — no person needed |
| **Automatically tested** | Latest 15 release | `fb-15` | Same |
| Supported, not tested | Everything else from 15.6 (the app's minimum) | — | — |

The base VMs run the *latest* release of each major; the app's minimum stays
macOS 15.6. Base VMs that don't exist yet are skipped (since 2026-10-20 all four
exist: `fb-15`, `fb-26`, `fb-27` and `fb-27-beta`).

### Running

All base VMs, automatic level (two VMs at a time, about 3 minutes per pair):

```
scripts/vm-test-all.sh "$(scripts/build-beta.sh)" --dev-build     # before tagging
scripts/vm-test-all.sh --tag v1.23.1-beta.1                        # the published DMG
```

With only the FITS Blaster volume (SSD not connected) this tests `fb-27-beta` and
ends as failed, "not a full release test". Fine for a quick check, never for a release.

One base VM: `scripts/vm-smoke.sh --tart fb-26 <app|dmg|--tag tag> [--dev-build]`.
The script clones the base VM, starts the clone without a window, waits for
the desktop, runs the checks, compares the metrics with the
[baselines](#5-metric-baselines-scriptsmetric-baselinespy) and deletes the
clone. Nothing to restore, nobody needed at the VM.

For the manual checks (fully tested level), one VM at a time:

```
scripts/vm-smoke.sh --tart fb-27-beta "$(scripts/build-beta.sh)" --dev-build --keep
```

`--keep` starts the clone with a window and leaves it running with the app
open. When you're done: `scripts/tart-cleanup.sh` (deletes all test clones,
never a base VM).

Each check prints `PASS`, `WARN`, `FAIL` or `SKIP`. Results are saved in
`tests/smoke-results/<time>-<vm>-<build>/` on this Mac (not committed):
`smoke.log` plus `out/` with the CSVs, the CLI's stderr, the filtered app log,
any crash reports and — for beta builds — `render/` with the rendered PNGs and
`backgrounds.csv`. `vm-test-all.sh` also keeps each VM's console output in
`tests/smoke-results/<time>-all/`.

The script still works with a VM that is already running and reachable over
SSH (`scripts/vm-smoke.sh <ssh-host> …`), for example a VM started by hand.

### 👤 YOU: before running

1. **Pick what to test:**
   - *Before tagging* (every release): a local beta build —
     `"$(scripts/build-beta.sh)" --dev-build`. `build-beta.sh` builds Release
     with the `BETA` flag, so the render check runs too. A pushed beta tag
     goes live to beta users immediately, so this is the only test that
     happens before users get the build.
   - *After the release workflow*: the published DMG — `--tag <tag>`. This
     also checks notarisation.
2. **No other VMs running.** macOS runs at most two VMs at a time, VMs from
   other apps included; `vm-test-all.sh` uses both places.
3. **Leave `--keep` windows alone** until the script has finished; clicking in
   them can affect the launch check.

### 👤 YOU: after running

For the fully tested level, run with `--keep`: the app is left open in the
clone's window. In that window:

1. **Window:** the main window is there, toolbar and sidebar look normal,
   full-screen and the traffic lights work.
2. **Open the sample set:** Open Folder… → the folder printed at the end of the
   run (`~/fb-smoke/<time>/sample/FITS-Blaster-Sample-M31`). All 8 thumbnails
   appear and the metrics fill in. **The two checkboxes in the open panel**
   (subfolders, REJECTED) must be clickable: they once weren't on macOS 27
   (2026-10-10, with `runModal`); since 1.24 the panel opens with `begin`.
   Check this on every macOS version you test by hand, and in the App Store build.
3. **Colour:** switch Colour on. The sky background should look roughly
   neutral grey — **not** magenta, green or strongly tinted. Frames 0041 and
   0042 are brighter (cloud); 0024–0028 can look slightly blue. Compare with
   the same folder on this Mac if in doubt. For beta builds, also open the
   PNGs in `out/render/` on this Mac (see [section 6](#6-cli---render-beta-builds-only)).
4. **Step through frames** with the arrow keys; flag one, reject one, undo.
5. **Quick Look:** in Finder, select a `.fits` file and press Space; check the
   icon view shows thumbnails.
6. **WARN lines:** open `out/app-log.txt` and read the fault messages. Most
   come from macOS itself; anything mentioning FITS Blaster's own code or
   repeating many times needs a closer look.
7. **Decide.** Any FAIL, or anything odd in steps 1–5, blocks the release until
   it is understood. Write down what you found (a line in the session notes
   or the release commit is enough).

Then delete the clone: `scripts/tart-cleanup.sh`.

### Which VMs

Every release: `vm-test-all.sh` (all base VMs, automatic level) and the manual
checks with `--keep` on `fb-27` and `fb-27-beta`. Also install the DMG normally
on this Mac.

### App Store builds (`--appstore`)

Build the App Store configuration locally and test it before uploading:

```
xcodebuild -project "FITS Blaster.xcodeproj" -scheme "FITS Blaster" -configuration "App Store" \
    -derivedDataPath <dir> ENABLE_CODE_COVERAGE=NO build
scripts/vm-test-all.sh "<dir>/Build/Products/App Store/FITS Blaster.app" --dev-build --appstore
scripts/vm-smoke.sh --tart fb-27-beta "<…>/FITS Blaster.app" --dev-build --appstore --keep
```

With `--appstore` the bundle check turns around: **Sparkle must be absent**
(build 198 was rejected for it) and the **app sandbox entitlement must be set**;
a network entitlement gives a warning. The command-line checks, rendering and
metric baselines are skipped: App Store builds have no command-line mode (the
binary opens the window instead). Install, signature, launch, crash and log
checks and Quick Look run as usual. The metrics are only checked by hand in the
manual checks (step 2), so do those on `fb-27-beta`, the newest macOS that
App Review is likely to use. First used for 1.23.1 (208) on 2026-10-22: all
four VMs passed, including Quick Look on macOS 15.8.1, which App Store build 202
didn't have.

---

## 3. Benchmarks and PixInsight comparison

**Benchmarks** measure load-and-measure speed on real data:

```
scripts/run-benchmark.sh v1.23 --rgb "<colour folder>" --mono "<mono folder>"
```

Results go to `tests/benchmarks/` (not committed). Test data lives in
`/Volumes/FITS Blaster/Test Data` (M31, California, Gamma Cygni, Rosette, ASI294MM SHO).

**PixInsight comparison:** run the CLI on a folder, then
`python3 scripts/compare.py <folder>` compares `frames.csv` with a
`SubframeSelector.csv` exported from PixInsight in the same folder (rank
correlation per metric).

👤 **YOU:**
- Run the benchmarks before and after any change that could affect speed, on
  a quiet Mac (no Xcode indexing, no other heavy apps), and compare.
- Run the PixInsight comparison after any change to FWHM, eccentricity, SNR or
  star detection. A drop in rank correlation needs an explanation.

---

## 4. Rendering tests on real data (`scripts/run-render-tests.sh`)

Checks what the app actually shows for real frames. Added after the colour-cast
bug (the M31 sample set rendered magenta with Colour on), which no test caught.

**Run:**

```
scripts/run-render-tests.sh           # sample set only, about 30 s including the build
scripts/run-render-tests.sh --full    # also the large folders, about 5 minutes
```

The tests (`RenderingTests` in the test target) are skipped in normal ⌘U runs;
the script switches them on by pointing `FB_TEST_DATA` at the baseline copy of the
test data, `/Volumes/FITS Blaster/Test Data (baselines)` (see
[the test data](#the-test-data-a-cloned-checked-copy) in section 5; `--data` for
another location), after checking it against its manifests.

### How they work

Each folder is loaded exactly as the app loads it (the same code the CLI
uses), with Colour on for colour cameras. For every frame the test reads the
image the viewer would show (1024 px), and measures the **sky background** of
each channel: the median pixel value, which stars and nebulae are too sparse
to move. 63 out of 255 is the 25% grey the stretch aims for.

The **typical frame** is the one with the median background in its folder.

| Folders | Must hold for the typical frame |
|---|---|
| Sample set (published zip, unpacked each run) | R, G and B within **4** levels of each other, each within **63 ± 6** |
| M31 night, California, Gamma Cygni 03-04 (`--full`) | Same |
| Rosette R, G, B — mono (`--full`) | Background within **63 ± 6** |
| Sh2 201 Hα, set `sky-spread` — mono (`--full`) | **Every** frame's background at least **26** (the shared-stretch limit 32/255 less the 6 levels of measuring room) |

**Why these limits** (measured 2026-10-13, typical frame R/G/B):

| Folder | Before the colour fix | After the fix |
|---|---|---|
| Sample set | 58/29/61 | 62/61/63 |
| M31 night | 62/59/61 | 62/61/61 |
| California | 58/63/60 | 62/64/64 |
| Gamma Cygni | 60/65/62 | 63/64/64 |
| Rosette (mono) | 63 | 63 |

After the fix the channels differ by at most 2 and stay within 2 of 63. Before
it they differed by up to 32 (the magenta you saw). The limits leave a little
room for harmless changes and still fail on the casts we had: the old code
fails on the sample set, California and Gamma Cygni.

Every other frame is **only reported**, not tested: real frames differ
(clouds, twilight, a brightening sky), and a limit there would be arbitrary.
The exception is `sky-spread` (GitHub issue #10): 9 mono Hα frames, clear sky
beside much brighter dusk frames. The shared grey stretch used to put the clear
frames' sky below its low clip (0/255, black); since the fix a frame the shared
clips would render below 32/255 keeps its own stretch, so no frame may be darker
than that.

### Output

For each folder the run prints every frame's background (typical frame marked
`[*]`), and saves to `tests/render-results/<time>/<folder>/` (not committed):

- `typical-<frame>.png` — the typical frame exactly as rendered
- `backgrounds.csv` — every frame's R, G, B background

### What they cannot check

- **Quick Look previews** — they use their own rendering code, in the
  extensions.
- **The Target BG and Stretch sliders** — applied on screen after rendering.
- **The display** — how macOS converts the colours for your screen.
- **Whether the colours are *right*** — only that the background is neutral
  and at the target level. A wrongly coloured nebula on a neutral background
  passes.

### 👤 YOU

- **When to run:** the sample set before every release; `--full` whenever the
  change touches loading, the stretch, colour or debayering.
- **Look at the PNGs.** Open the typical frames in `tests/render-results/`
  and check they look right — neutral sky, no tint, stars and the target
  visible. The numbers only catch a tinted background.
- **Read the per-frame table.** Frames far from the rest should have a reason
  you recognise (cloud, twilight, moon). Frames that look odd without a reason
  need a closer look.
- **If a test fails,** find out whether it's a bug or an intended change.
  Change the limits only with a written reason in the commit, and update the
  table above.
- **The test data must stay as it is.** Adding or removing frames in these
  folders changes the medians; if you have to, rerun and update the table.

---

## 5. Metric baselines (`scripts/metric-baselines.py`)

Checks that FWHM, eccentricity, SNR, star count, PSF signal weight and score
stay the same from version to version, unless we change them on purpose. It
runs the command-line mode — the same code the app uses for its metrics — on
the test datasets and compares every frame with the CSVs in `tests/baselines/`.

**Run:**

```
scripts/metric-baselines.py            # builds the current checkout (Release), all datasets, about 30 s + build
scripts/metric-baselines.py --quick    # sample set only
scripts/metric-baselines.py --only asi294mm-sho                             # one dataset (repeatable)
scripts/metric-baselines.py --app "/Applications/FITS Blaster Beta.app"     # an installed or downloaded build
scripts/metric-baselines.py --smoke-results tests/smoke-results/<run>      # CSVs from a VM smoke test (sample set)
```

Datasets: the sample set (unpacked from the published zip), the M31 night,
California, Gamma Cygni 03-04, Rosette R, G and B, and ASI294MM SHO (mono
narrowband H/O/S, `.fit` files, single-letter filter names; added 2026-10-21),
and M42 10 s and 180 s (OSC, one night, two exposure times; added 2026-10-25),
and `sky-spread` (9 mono Hα frames from GitHub issue #10, clear sky beside dusk
frames; added 2026-11-05; the frames' owner agreed to them being kept for testing,
they stay outside the repo), and `ngc253-cdk14` (40 mono L/R/G/B frames from a
CDK14 at 0.30″/px with stars of 11–17 px, master-plan 13i; added 2026-11-05 with
the owner's permission; frames and the PixInsight/APP reference tables stay
outside the repo, in the set's `reference` folder).
The M42 baselines were known to be wrong across exposure times (star count and
SNR fell at 180 s; `FWHM-comparison.md` set 3). Since master-plan steps 13a and
13b (2026-11-01) SNR, PSF·S and the score are higher at 180 s; the star count is
still lower at 180 s than at 10 s (open in step 13).
Each run's CLI output is kept in `tests/baseline-results/<time>/` (not committed).
To add a dataset: add it to `DATASETS` in `scripts/testdata.py`, run
`scripts/baseline-data.py create --only <name>`, then write only its baseline with
`--only <name> --update`. A plain `--update` rewrites every baseline.

### The test data: a cloned, checked copy

Both this script and the rendering tests read **`/Volumes/FITS Blaster/Test Data (baselines)`**,
not `Test Data` itself (since 2026-10-24). Rejecting, moving or deleting frames
in `Test Data` while trying out the app used to break the baselines: on
2026-10-24 four M31 frames moved back from REJECTED and m31-night failed with
"frames not in the baseline", although no metric had changed.

- **A clone, not a copy.** `scripts/baseline-data.py create` makes the folders
  with `cp -c` (APFS clonefile): separate files that share their data blocks
  with the originals. The first eight sets (11 GB of files) took about 1 MB.
  The space only grows when a file in one of the two places is changed or deleted.
  Clones only work within a volume, so the copy sits next to `Test Data`.
- **A manifest per set.** `tests/baselines/<set>.sha256` lists the files the
  tests read (the FITS files directly in the set's folder, or the sample zip)
  with their SHA-256. `metric-baselines.py` and `run-render-tests.sh` check
  it before anything else and stop with **TEST DATA CHANGED** and the missing,
  extra or changed files (exit 2) instead of comparing metrics.
  `scripts/baseline-data.py verify` checks all sets on its own (`--only`,
  `--render`, `--render-full`).
- **Not locked.** The copy isn't write-protected; the manifests catch changes
  but don't prevent them. Don't open `Test Data (baselines)` in the app.

**Restoring `Test Data`.** If frames of a set get deleted from `Test Data`,
`scripts/baseline-data.py restore [--only <set>]` clones them back from the
baseline copy (no extra space). It only adds missing files and never
overwrites one; a changed file is reported. `verify --data "/Volumes/FITS
Blaster/Test Data"` shows what differs. This covers the frames the tests read;
for everything else in `Test Data` there is the CCC backup (a separate task
since 2026-10-25).

**Changing a set on purpose** (new frames, a different selection): delete the
set's folder in `Test Data (baselines)` and its `.sha256`, run
`scripts/baseline-data.py create --only <set>` (it clones the current state
of `Test Data`), then `scripts/metric-baselines.py --only <set> --update`, and
commit the manifest and baseline together with the reason.

### What it checks

Per frame, the new value must be within this distance of the baseline:

| Metric | Allowed | Why |
|---|---|---|
| FWHM | ± 0.01 px | one step in the last digit the CSV writes (a value on a rounding edge can flip) |
| Eccentricity | ± 0.001 | same |
| SNR | ± 0.1 | same |
| Stars | ± 1 | one step in the last digit (until 2026-10-31 ± 0.5%, at least 3: star counts varied slightly between runs) |
| PSF·S | ± 0.1 | same |
| Score | ± 1 | whole numbers, relative to the folder |

And with the standard filter (`-f 1.5 -e 0.5 -p 0.5`, as in the VM smoke test)
**exactly the same frames** must be kept. A frame that flips is shown with its
values next to the folder medians, so you can see how close to the limit it was.
Frames missing from or added to a folder also fail.

### Background: results are reproducible

When this was built (2026-10-13), identical runs on the same Mac gave slightly
different numbers: star counts ±2 everywhere, and on Gamma Cygni SNR up to
2.8% and PSF·S up to 1.8%. The cause was the star detection: the GPU returns
candidates in a random order, and stars with exactly the same peak value
(common in 16-bit data, especially saturated stars) kept that random order, so
different stars were picked and measured. Fixed in 1.23.1 by breaking ties on
position and combining parallel measurements in a fixed order. After that, repeated
runs gave byte-identical results — except on frames with more than 50,000 star
candidates (local maxima above the detection threshold): the GPU kernel stored the
first 50,000 to arrive, so the GPU's thread order still decided which ones were
used. In the baselines only m31-night `#0026` (50,455 candidates) was affected:
3371–3373 stars over identical runs, in 1.23.1 too (found 2026-10-29, fixed
2026-10-31). The detection now runs a second pass with room for every candidate
when the first list is too small, and that frame gives 3389 stars on every run.
`MetricsDeterminismTests` and `DetectionCapacityTests` guard this.

Builds before the fix (beta 10, App Store build 202) still vary, so they can
fail on Gamma Cygni against these baselines. That is expected.

### 👤 YOU

- **When to run:** before every release, and after any change to star
  detection, metrics, the score, the auto-flag filter or FITS reading.
- **If it fails, don't update the baselines to make it pass.** First decide:
  - *A bug?* Fix the code.
  - *An intended change?* Check that the size and direction make sense —
    the failure list shows old → new for every frame. Then run the
    PixInsight comparison on M31 (`scripts/compare.py "/Volumes/FITS Blaster/Test Data/M31/LIGHT"`
    after a CLI run there) and check the rank correlation didn't get worse.
    `compare.py` needs `frames.csv` (the CLI export) and `SubframeSelector.csv`
    in that folder; both were deleted in the clean-up of 2026-11-30, so export
    them again first (SubframeSelector on the kept frames, Moffat β = 4).
- **Updating:** `scripts/metric-baselines.py --update` prints how every metric
  changed per dataset and writes the new baselines plus
  `tests/baselines/baselines.json` (which build, commit and macOS made them).
  Look at `git diff tests/baselines`, then commit with the reason in the message.
- **A change in which frames the filter keeps** is a change users see in
  Auto-Flag. Treat it as a behaviour change, not noise.
- **Keep the test data unchanged** — adding or removing frames changes every
  relative metric and the score.

---

## 6. CLI `--render` (beta builds only)

A test-only option of the command-line mode that writes what the app shows:

```
"FITS Blaster.app/Contents/MacOS/FITS Blaster" <folder> --render <dir> [--render-typical]
```

- `<dir>/<folder>/<frame>.png` — each frame's display image (at most 1024 px,
  about 1.5 MB). Colour frames are rendered as the app shows them with Colour
  on; mono frames in greyscale.
- `<dir>/backgrounds.csv` — every frame's background R, G, B (0–255), its view
  (`colour`, `mono`, or `grey` for a colour frame that didn't get a colour
  render — a bug) and which frame is the folder's typical one.
- `--render-typical` — write only each folder's typical frame as a PNG (the CSV
  still lists every frame). For large folders: a full night is hundreds of MB.
- The metrics CSV is written as usual and is identical with or without
  `--render`.

It measures with the same code as the rendering tests (`RenderedPixels.swift`).
It writes data only; the VM smoke test judges it (see section 2). Run by hand
on this Mac, it is a quick way to see how a folder renders without opening the
app.

### Beta builds only

Decided 2026-10-13: the option exists only in beta builds, not in stable or App
Store builds, and is not listed in `--help`. The code is compiled in only when
the `BETA` compilation condition is set (or in Debug builds):

- the release workflow sets `BETA` for tags containing `beta`;
- `scripts/build-beta.sh` sets it for local builds;
- a stable build doesn't contain the code. It ignores `--render` like any
  unknown option and writes no PNGs; the smoke test reports **SKIP**.

Cost: none in stable builds, and none in beta builds unless `--render` is
given. With it, the CLI does the extra colour pass the app does with Colour on,
plus the PNGs: on this Mac the M31 night (39 frames) took about 8 s instead of
about 2.5 s.

### 👤 YOU

- **Look at the PNGs** from every VM run of a beta build
  (`tests/smoke-results/<run>/out/render/`). The check only catches a tinted
  or wrongly levelled *typical* frame; a tint in one frame, a wrong-looking
  target, banding or artefacts need your eyes. Compare with this Mac
  (`scripts/run-render-tests.sh` or `--render` by hand) if in doubt.
- **A SKIP on a beta build is a failure** — it means the build lacks `BETA`
  (wrong build script or a workflow change).
- **Keep the limits in step:** they are in `RenderingTests.swift` and
  `scripts/vm-smoke-remote.sh`; change both together, with a reason.

---

## 7. SwiftLint (`scripts/lint.sh`)

SwiftLint comes from Homebrew (`brew install swiftlint`); it is not a project dependency
and runs neither in Xcode nor in the release pipeline (Tom, 2026-11-05). Run it before a
commit that touches Swift code; it must report nothing:

```
scripts/lint.sh                    # exit 0 when there are no new findings
scripts/lint.sh --write-baseline   # record the current findings as the baseline
```

The rules are in `.swiftlint.yml` with the reason for each change from the defaults:
aligned columns allowed (`comma`, `colon`, `opening_brace`, `statement_position` off),
trailing commas allowed, `= nil` allowed (`@Entry` needs it), short math names (`x`, `dx`,
`r2`) allowed, lines up to 160 characters. Custom rules flag the `CLAUDE.md` patterns
(`foregroundColor`, `cornerRadius()`, `DispatchQueue.main.async`,
`Task.sleep(nanoseconds:)`, `replacingOccurrences`, `ObservableObject`, `AnyView`,
`NavigationView`, `tabItem`, `showsIndicators: false`, `fontWeight(.bold)`).

`.swiftlint-baseline.json` holds the 104 findings that existed when SwiftLint was
introduced, all of them size and complexity rules (long functions and types, many
parameters, large tuples, complex functions; e.g. `ImageStore`, `CLIRunner`,
`ContentView`, `FITSHeader.parseHeader`). They are not reported; new code is held to the
default limits. They go away as master-plan steps 10–15 restructure those files; rewrite
the baseline with `--write-baseline` only after such a change, never to hide a new finding.

A finding SwiftLint gets wrong is silenced on that line with
`// swiftlint:disable:next <rule>` and a comment saying why (for example `String(decoding:)`
in `ImageStoreFileOperations.swift`, which repairs invalid UTF-8 on purpose).

## VMs

The test VMs are [Tart](https://tart.run) VMs (Cirrus Labs; free on personal
computers). Tart replaced VirtualBuddy on 2026-10-15 because it can be driven
from scripts: clone, start, stop and delete.

### Base VMs

| Base VM | macOS | Level | Created with |
|---|---|---|---|
| `fb-27-beta` | 27.4 beta (26D5036g) | Fully tested | `tart-create-base.sh` (2026-12-16, licence clicks needed, 5 minutes + 13 to settle), 120 GB disk; installer from betaprofile.dev, SHA-256 checked. Built on the SSD and copied to the FITS Blaster volume with `tart-copy-vm.py`. Replaced 27.3 beta 2 (26C5047e, 2026-11-25) |
| `fb-27` | 27.3.1 (26C91) | Fully tested | `tart-create-base.sh` (2026-12-22, no clicks needed, 5 minutes + 14 to settle), 120 GB disk; general installer `UniversalMac_27.3.1_26C91_Restore.ipsw`, SHA-256 checked. Replaced 27.3 (26C62, 2026-12-16) |
| `fb-26` | 26.7.5 (25G450) | Automatically tested | `--manual` from 26.6.2 (2026-10-15); resized to 120 GB (2026-10-28); upgraded with the full installer to 26.7.2 (2026-10-28), 26.7.4 (2026-12-16) and 26.7.5 (2026-12-22), no clicks needed |
| `fb-15` | 15.8.5 (24H350) | Automatically tested | `--manual` from 15.6.1 (2026-10-15); resized to 120 GB (2026-10-28); upgraded to 15.8.1 (2026-10-15), and with the full installer to 15.8.2 (2026-10-28), 15.8.4 (2026-12-16) and 15.8.5 (2026-12-22), no clicks needed |

**Disk size: 120 GB** (since 2026-10-28; `tart-create-base.sh` uses it). An
upgrade with Apple's full installer needs about 67 GB in the system container:
the installer app (about 18 GB) plus the upgrade. On 80 GB, 26.6.2 → 26.7.2
refused: "An additional 10.06 GB of space is needed to install on this disk".
On Tart's default 50 GB, even the smaller Software Update download of 26.7.1
refused ("a total of 21.55 GB is required"). The disk is sparse: on this Mac a
VM only takes what macOS writes (about 30 GB). All four VMs have 120 GB now. The
two 27 VMs are rebuilt rather than upgraded: 27 gets new VM installers. A smaller
VM can be enlarged afterwards (*Resize a base VM*).

Every base VM: user `fitstester` (password in the Keychain, item `fb-test-vm`),
automatic login, FileVault off, Remote Login on, **all automatic updates off**
(so a VM only changes when we update it), screen lock, sleep and screensaver
off, `sudo shutdown` allowed without a password, SSH key
`~/.ssh/fitsvm_ed25519`.

Why no screen lock: if the display sleeps and locks, macOS remembers it, and
after the next automatic login the screen is locked again (found on `fb-15`,
2026-10-15). The tests pass behind a locked screen, but the manual checks
would need the password. Everything else as on a normal
user's Mac: SIP and Gatekeeper on, no extra software.

A base VM is **never started for tests**: every test runs on a clone
(`<base>-smoke-<time>`), made instantly with APFS copy-on-write and deleted
afterwards.

**Where:** two Tart homes (since 2026-10-23), each VM in one of them only:

| Home | VMs | Connected |
|---|---|---|
| `/Volumes/FITS Blaster/Tart` | `fb-27-beta` (quick tests) | always |
| `/Volumes/FITS Blaster External/Tart` (external SSD, 1 TB, APFS) | `fb-15`, `fb-26`, `fb-27` | for releases; two ports, three devices |

The scripts find each VM's home themselves and make its clones next to it
(APFS copy-on-write only works within a volume). Without the SSD:
`vm-smoke.sh --tart fb-27-beta` works; `vm-test-all.sh` tests fb-27-beta,
reports the others as SKIP and **ends as failed, "not a full release test"**;
`tart-cleanup.sh` only checks the FITS Blaster volume. **Before every (beta)
tag, connect the SSD**: all four VMs must pass. A new base VM goes on the SSD;
for the internal one, prefix `TART_HOME="/Volumes/FITS Blaster/Tart"` to
`tart-create-base.sh`. When you run `tart` by hand, set the home yourself, e.g.
`export TART_HOME="/Volumes/FITS Blaster External/Tart"`. A macOS VM takes about 25–30 GB;
clones almost nothing until they change. Copying a VM to another volume:
`ditto` writes the disk image out in full (a 50–80 GB file each); `cp -Rp`
keeps it sparse but checks every 4 KB block, at about 0.6 MB/s (hours per VM).
`scripts/tart-copy-vm.py <source VM folder> <destination VM folder>` copies
only the data regions (`SEEK_DATA`/`SEEK_HOLE`), so the image stays sparse, at
drive speed: the move to the SSD took under 2 minutes for 76 GB. Shut the VM
down first and compare `shasum -a 256` of both `disk.img` files afterwards.

**Tart itself:** version 2.41.0 in `~/Applications/tart.app`, with `tart` linked
in `~/.local/bin`. Installed from the
[GitHub release](https://github.com/cirruslabs/tart/releases) (checksum and
notarisation checked): the Cirrus Labs Homebrew formula was broken with
Homebrew 7 on 2026-10-14.

### Create a base VM

macOS 27 and later (scripted; with a beta installer three clicks):

```
scripts/tart-create-base.sh fb-27 <ipsw-file-or-url>
```

Apple's guest provisioning creates the user and turns on automatic login and
Remote Login; the script then installs the SSH key, sets the rest, checks it
and shuts the VM down. Takes about 7 minutes from a release installer (27.0.1:
desktop 30 s after the first boot), about 12 from a beta installer.

macOS 15 and 26 (no provisioning before 27):

```
scripts/tart-create-base.sh fb-26 <ipsw-file-or-url> --manual
```

Apple only publishes VM installers up to the last release before the next
major: **15.6.1** and **26.6.2**. List: `curl -s 'https://api.ipsw.me/v4/device/VirtualMac2,1?type=ipsw'`.
Later 15.x and 26.x come from Apple's full installer (*Update a base VM*).

Installers are downloaded when a VM is built or upgraded and deleted
afterwards (since 2026-11-26; until then the 27.2 IPSW and the 26.7.2 and
15.8.2 full installers were kept on the SSD in `Tart/ipsw/`). A large download
from Apple's CDN can break off ("Connection reset by peer"); resume it with
`curl -C -`. Check an IPSW against the SHA-256 on
ipsw.me, a full installer with `pkgutil --check-signature` ("signed Apple
Software") and its version in Apple's software catalog.

👤 **YOU:**
- **macOS 27+ beta installers:** watch the VM window. About 4 minutes in,
  the licence agreement appears: **Agree** (twice), then **Get Started**.
  Nothing else; the script continues by itself. Release installers (checked
  with 27.0.1) need no clicks at all.
- **`--manual`:** go through Setup Assistant as the script prints (account
  `fitstester` with the Keychain password, no Apple ID, FileVault off; then
  automatic login, Remote Login and all automatic updates off in System
  Settings).
- **15 and 26 only:** after the script has finished, update the VM to the
  latest release (see *Update a base VM*).
- **`--manual`: set automatic login before turning on Remote Login**, or the
  script sees the desktop too early and stops with "Not as expected:
  auto-login" (it leaves the VM running; finish the settings and ask Claude to
  rerun the check and shut it down).
- **Never use *Stop* in the Tart window, or `tart stop`, on a base VM.** It
  pulls the plug (no proper shutdown). It's fine for test clones.

### Update a base VM

**macOS 27 (release or beta):** build a new base VM from the new installer
(IPSW), smoke-test it, then delete the old one and rename the new one. For
`fb-27-beta` keep the internal home:

```
TART_HOME="/Volumes/FITS Blaster/Tart" scripts/tart-create-base.sh fb-27-beta-new <ipsw>
scripts/vm-smoke.sh --tart fb-27-beta-new --tag <latest release tag> --quit
TART_HOME="/Volumes/FITS Blaster/Tart" tart delete fb-27-beta
TART_HOME="/Volumes/FITS Blaster/Tart" tart rename fb-27-beta-new fb-27-beta
```

**macOS 15 and 26** (no new IPSWs): upgrade with Apple's full installer,
`InstallAssistant.pkg` (about 15–18 GB, from swcdn.apple.com; Tom found the
links for 26.7.2 and 15.8.2, and their version was checked in Apple's software
catalog, `swscan.apple.com/content/catalogs/others/index-26-…merged-1.sucatalog`). Done this
way for 26.7.2 and 15.8.2 on 2026-10-28, for 26.7.4 and 15.8.4 on 2026-12-16 and for 26.7.5 and 15.8.5 on 2026-12-22, without clicks
(25–30 minutes to install, then about 10 to settle; the window may show a locked screen, which a clone of `fb-26` didn't have):

```
export TART_HOME="/Volumes/FITS Blaster External/Tart"
scripts/tart-resize-base.sh fb-26 fb-26-new 120        # disk smaller than 120 GB
tart clone fb-26 fb-26-new                             # or this, if it is 120 GB already
scripts/tart-upgrade-base.sh fb-26-new "$TART_HOME/ipsw/InstallAssistant_26.7.5_25G450.pkg" 26.7.5
scripts/vm-smoke.sh --tart fb-26-new --tag <latest release tag> --quit
tart delete fb-26; tart rename fb-26-new fb-26
```

The upgrade runs on a copy, so the base stays usable if it fails.

`tart-upgrade-base.sh` starts the VM with a window and the installer's folder
shared read-only, installs the "Install macOS" app from the pkg, runs its
`startosinstall` (prepare about 20 minutes, then the VM restarts and
installs), waits for the new version, removes the installer app, turns every
automatic update off again (the upgrade had removed `AutomaticCheckEnabled`),
waits until the VM is quiet and shuts it down properly. Without a 120 GB disk
`startosinstall` stops with "The target volume does not have enough free
space"; the script then stops too and leaves the VM running.

The earlier way, used for 15.8.1 on a 50 GB disk (2026-10-15), is Software
Update over SSH: `softwareupdate --list`, then install **only the
macOS update for that major** (not the upgrade to 27, not Safari):

```
sudo softwareupdate --install 'macOS Sequoia 15.8.1-24H32' --restart --agree-to-license --user fitstester --stdinpass
```

(`sudo` and `--stdinpass` each read the password on stdin; pipe it in twice from
the Keychain.) Then wait until the VM is quiet and shut down with `sudo
shutdown -h now` over SSH. Update the table above either way.

**Let a base VM settle before shutting it down.** After its first boot or an
update, macOS downloads and unpacks components (Apple Intelligence, widgets,
Shortcuts, then an XProtect scan) for 10–15 minutes, with load peaks above
200. A base VM shut down before that has finished makes *every* clone start
the work again. Found on `fb-27` (2026-10-23): runs took over 10 minutes
instead of 2, scp lost its connection and Gatekeeper's online notarisation
check failed ("Unnotarized Developer ID") although the DMG was fine. After
the base had settled, the same test passed in 108 s. `tart-create-base.sh`
waits for this itself (`tart_wait_quiet` in `tart-lib.sh`: load under 1.5 for
5 minutes); after an update, watch `sysctl -n vm.loadavg` over SSH until it
stays low.

Known oddity: `softwareupdate --schedule` reports "Automatic checking for
updates is turned on" even when the setting is off (seen on 15.8.1 and
26.7.2). Check the settings themselves with `defaults read
/Library/Preferences/com.apple.SoftwareUpdate` instead: `AutomaticCheckEnabled`,
`AutomaticDownload`, `AutomaticallyInstallMacOSUpdates`, `ConfigDataInstall`
and `CriticalUpdateInstall` all 0.

### Resize a base VM

`scripts/tart-resize-base.sh <base> <new-name> <GB>` makes a copy of a base VM
with a larger disk, in 1–2 minutes and without clicks; the base itself is not
changed. It runs [Packer](https://developer.hashicorp.com/packer) with the
[Tart plugin](https://github.com/cirruslabs/packer-plugin-tart)
(`scripts/tart-resize.pkr.hcl`, `recovery_partition = "relocate"`):

1. `tart set --disk-size` makes the disk file larger.
2. On the host, the plugin moves the recovery partition from just behind the
   system container to the end of the disk (it copies it out, rewrites the
   partition table and copies it back). That partition is what stopped the
   container from growing, and deleting it instead breaks macOS updates.
3. Over SSH, `diskutil repairDisk` and `diskutil apfs resizeContainer … 0` give
   the new space to macOS (an APFS check runs first).

Checked 2026-10-28: `fb-26` 50 → 80 → 120 GB and `fb-15` 50 → 120 GB; the
container grew to 114 GB, the recovery partition sits at the end, and the
upgrade to 26.7.2 installed afterwards — so updates still work. Packer 1.16.2
is in `~/.local/bin/packer` (from releases.hashicorp.com, checksum and
HashiCorp's Developer ID signature checked); `packer init` installs the plugin
(1.21.0) in `~/.config/packer/plugins`.

### Clean up

`scripts/tart-cleanup.sh` stops and deletes all test clones. `tart list` shows
all VMs; `tart delete <name>` removes one.

### Facts the scripts rely on

Checked 2026-10-14/15 (Tart 2.41.0, macOS 27.0 host):
- `tart stop` and *Stop* are a hard power-off. *Request Stop* (or `kill -USR2`
  to `tart run`) asks macOS to shut down: it shows "Are you sure you want to
  shut down your computer now?" and only shuts down after a click.
- macOS runs **at most two VMs at a time** (any tool); a third fails with "The
  number of VMs exceeds the system limit".
- A clone gets a new network address; scripts ask `tart ip`.
- Started without a window, a clone still logs in automatically and the app
  can be launched (desktop session with Finder and Dock).
- The SSH login works before the first-boot setup has finished; shutting down
  then brings Setup Assistant back. The scripts wait for the desktop.
- On first boot, Setup Assistant needs a window: without one it waits on the
  licence screen where nobody can see it.
- Renders and metrics of the sample set are byte-identical on macOS 15.8.1,
  26.6.2, 27.0.1 and 27.2 beta 3 (2026-10-15); the metric baselines also pass
  on 15.8.2, 26.7.2 and 27.2 (2026-10-28).
- `vm-test-all.sh` on three base VMs takes about 7 minutes.

### VirtualBuddy: removed

The VirtualBuddy VM with macOS 27.2 beta 1 (26B5086k), the build on which App
Review's build 199 crash reproduced, was kept until App Store build 202 was
approved. It was removed on 2026-10-20, with VirtualBuddy's settings and the
`fitsvm` SSH entry. The key `~/.ssh/fitsvm_ed25519` stays: the Tart VMs use it.
