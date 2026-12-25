# Package notes — Zen 1 GCC tuning package

Assembled 2026-12-25, completed and published 2026-12-25 (publication
approved by Darek 2026-12-25 09:46 ET).

## Contents

- README.md — the findings writeup, all numbers filled in, including the
  stage 3a llama A/B.
- patches/0001 — dot_prod cost 1 -> 3 for znver1. Context regenerated
  2026-12-25 against GCC master (gcc-mirror commit
  eb3a5bc50cff199934305bdd8ae0c0c19c5990c5) and verified with
  git apply --check on a pristine checkout, individually and in sequence
  with 0002.
- patches/0002 — sqrtss 10 -> 14 / sqrtsd 15 -> 20 for znver1. Same
  regeneration and verification as 0001.
- patches/0003-WITHHELD — AVX128_OPTIMAL mask removal: stays withheld
  after TSVC (scatter 5.2x regression under the bare width preference,
  dependence-loop regressions ~2x; reasoning and numbers inside).
- docs/AUDIT.md — stage 1 audit (10 flagged rows, 8 checked-and-clear).
- docs/RESULTS.md — stage 2 measurements incl. the 2026-12-25 TSVC full
  suite and quiet re-runs, caveat dispositions, Patch 3 disposition.
- docs/TUNE-TEST-PREP.md — Strata scope finding (prebuilt binary; tune
  test can only re-run it as a control) and the Magnitude host-build A/B
  spec (seismic-cuda cargo test fixtures, exact commands).
- docs/TUNE-TEST-RESULTS.md — the tune test as run 2026-12-25: stage 3a
  llama A/B (quiet-window sandwich), Magnitude target-cpu A/B, Strata
  control re-run, with the contention record.
- data/raw/ — all raw outputs: Dec 24 bench per-variant files + asm,
  Dec 25 TSVC per-variant outputs + wall times, quiet bench re-runs,
  quiet_run.log, and the tune-test records (zen1_ab_*.jsonl,
  zen1_strata_control*.jsonl, magnitude-tune-timing.log).
- src/ — bench.c and run.sh (the harness; TSVC_2 sources themselves are
  upstream and not redistributed here).
