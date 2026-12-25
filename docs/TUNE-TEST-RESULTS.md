# Tune test results — stage 3a llama A/B, Magnitude host build, Strata control

Run 2026-12-25 on the aibox (Ryzen 7 1700X at 3900 MHz, GTX 1070 Ti).
Raw records: data/raw/zen1_ab_*.jsonl, data/raw/zen1_strata_control*.jsonl,
data/raw/magnitude-tune-timing.log.

Contention record: a parallel Magnitude M16 lane compiled on the same box
during the first production-binary pass. Its rustc processes were reniced
to yield, and the production legs were re-run afterwards in a quiet window
(load1 ~1.5) as the baseline of record (an A/B/A sandwich). The first
production pass is kept in the raw data (zen1_ab_prod.jsonl) with its
short-leg runs [3.82, 20.67, 23.92] showing the contention; it is not used
for any comparison. The prefill-depth records of the first pass ran after
the contention drained and agree with the quiet re-run where they overlap.

## Stage 3a — llama.cpp, -mtune=znver2 over native znver1

Test build: scratch copy of the production tree (llama-dp4a-port@f54e17733),
GGML_NATIVE off, flags "-march=znver1 -mtune=znver2" (verified in the
ggml-cpu flags.make; the ISA extension set matches the production native
build). Baseline: the production binary itself (-march=native). Both ran
standalone on :18080 with the production smart-seat preset (Qwen4-35B-A3B
UD-Q4_K_M, cpu-moe 2000/0.99, ubatch 2048, q8_0 KV, threads 8/16), same
three-engine harness legs, GPU serial.

| Leg | Production (znver1) | Test (znver2 tune) |
|---|---|---|
| short decode512, 3 runs (tok/s) | 26.94, 26.08, 29.05 (median 26.94) | 27.40, 28.96, 28.85 (median 28.85) |
| decode at 128k (tok/s) | 25.18 | 25.23 |
| prefill at 128k (tok/s) | 174.52 | 174.76 |
| prefill 8k (tok/s) | 491.14 | 489.71 |
| prefill 32k (tok/s) | 395.62 | 396.24 |
| prefill 64k (tok/s) | 285.88 | 285.18 |
| prefill 128k (tok/s) | 179.32 | 179.12 |
| decode at 8k/32k/64k/128k (tok/s) | 24.52 / 25.09 / 25.07 / 23.71 | 25.47 / 25.87 / 25.02 / 23.64 |

Read: short-context decode medians differ by about 7% (means by about 4%)
with overlapping run ranges; decode at 128k and every prefill depth are
identical within 1%. The production hot loops are hand-written intrinsics,
so the tune flag has little to act on. On this workload the flag costs
nothing and buys nothing measurable beyond a small short-decode edge that
sits inside the run-to-run spread.

## Magnitude leg — seismic-cuda cargo suite, RUSTFLAGS target-cpu

Repo /data/src/magnitude-pascal, HEAD
24a314f34f06592059e296c145569d7c34e03057 at run time (the M16 staircase
lane moves this HEAD; the prep note recorded 5371cac). Workspace root is
inference/ (the prep commands assumed the repo root; the crate lives at
inference/seismic/backends/cuda). rustc 1.91.1.

Correctness gate: znver1 and znver2 builds both pass with the recorded
fixture counts, default 113 passed / 0 failed / 3 ignored, pascal-profile
114 / 0 / 3. The znver2 test binaries run on the 1700X (no SIGILL).

Timing (prep protocol is 5 single runs per binary; a single run of this
suite takes about 0.05 s, below useful timer resolution, so each timed
sample is 20 consecutive runs of the binary, pinned to CPU 2, standing
no-GPU env; 5 samples per binary, median shown):

| Binary | 20-run wall samples (s) | Median per run |
|---|---|---|
| znver1 default | 1.69, 1.68, 1.50, 1.59, 1.53 | 79.5 ms |
| znver1 pascal-profile | 1.68, 1.62, 1.68, 1.62, 1.59 | 81.0 ms |
| znver2 default | 1.63, 1.65, 1.66, 1.54, 1.61 | 81.5 ms |
| znver2 pascal-profile | 1.54, 1.56, 1.57, 1.60, 1.58 | 78.5 ms |

All four medians sit within about 3% of each other: no measurable effect
of target-cpu=znver2 on this suite. The suite is fixture and startup
work; there is little sustained arithmetic for a tune change to move.

Build time (secondary): one pair of clean builds of the default config
into fresh target dirs measured 141.66 s (znver1) vs 173.10 s (znver2).
The second build overlapped the start of the parallel lane's compile
burst, so treat the gap as an upper bound, not a measurement.

## Strata leg — control re-run only

Strata 0.2.40 is a prebuilt AppImage; nothing of the engine is built on
our side, so no tune flag can be applied. The standard short leg was
re-run unchanged on the production binary and pack, three times:

- 15:52 ET: [25.9, 28.0, 34.2]
- 15:57 ET: [23.5, 24.6, 24.2]
- 15:58 ET: [30.9, 30.4, 24.2]

Dec 24 quiet-box row for the same leg: [37.7, 38.4, 39.7]. The control
runs above were taken while the parallel lane was active (load1 about
11-14), and the spread inside each run set is wide. Binary, pack, and
config were unchanged, so no tune effect exists to measure here; the
movement tracks host load, which is what the prep note predicted a
control movement would mean. Reported as a control, not a result.
