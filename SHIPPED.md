# SHIPPED — Zen 1 GCC tuning package

Shipped 2026-12-25.

- Repo: https://github.com/darek225/zen1-gcc-tuning (public, main @ 5c79190)
- Release: v1.0.0 — https://github.com/darek225/zen1-gcc-tuning/releases/tag/v1.0.0
  (notes = the findings writeup, README.md)

Final numbers that landed with the ship:

- Stage 3a llama A/B (-mtune=znver2 over -march=znver1 vs production
  -march=native, quiet window): short decode median 28.85 vs 26.94 tok/s
  (runs 27.40/28.96/28.85 vs 26.94/26.08/29.05); decode at 128k 25.23 vs
  25.18 tok/s; prefill at 128k 174.76 vs 174.52 tok/s; prefill at
  8k/32k/64k/128k within 1% at every depth. Verdict in the writeup: the
  flag costs nothing and buys nothing measurable on this workload.
- Magnitude tune leg (seismic-cuda, HEAD
  24a314f34f06592059e296c145569d7c34e03057): fixture counts unchanged
  (113/0/3 default, 114/0/3 pascal-profile) under target-cpu=znver2, no
  SIGILL on Zen 1, suite timing medians within ~3% across all four
  binaries (78.5-81.5 ms per run). Clean-build pair 141.66 s (znver1) vs
  173.10 s (znver2), second build overlapped a parallel lane's burst, so
  the gap is recorded as an upper bound.
- Strata control (prebuilt 0.2.40, short leg, unchanged): [25.9, 28.0,
  34.2], [23.5, 24.6, 24.2], [30.9, 30.4, 24.2] under load1 ~11-14 from
  the parallel M16 lane, vs the Dec 24 quiet row [37.7, 38.4, 39.7].
  Recorded as a control: binary and pack unchanged, movement tracks
  host load.
- Patches 0001/0002 regenerated against GCC master (gcc-mirror
  eb3a5bc50cff199934305bdd8ae0c0c19c5990c5) and verified with
  git apply --check on a pristine checkout, individually and in
  sequence. Patch 3 stays withheld, as documented in the package.

Box state at close: production router /health 200, production build and
router untouched; the test build lives in the scratch tree
/data/src/llama-zen1-tune2. Xid count went 10 at open to 13 at the final
check; all 3 new Xids belong to the parallel Magnitude lane's
magnitude-main GPU processes (pids 347559 and 533291), none to this
task's test processes.
