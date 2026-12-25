# Tune test prep — Strata scope finding + Magnitude host-build prep

Prepared 2026-12-25 (ZEN1-PACKAGE-PART1, CPU-only lane). The tune test itself
(llama stage 3a A/B + three-engine comparison) is a separate, later dispatch.
This note fixes the scope of the Strata and Magnitude legs so that lane does
not have to re-derive it. Box facts verified by direct inspection 2026-12-25.

## Strata leg — what exists on our side, and what a tune test can measure

What Strata is on this box (all verified on disk):

- A closed, prebuilt engine. Installs are upstream AppImages in /data/strata
  (Strata-0.2.37 and Strata-0.2.40 linux-x86_64), plus the extracted 0.2.40
  squashfs at /data/strata/squashfs-0.2.40. The running stack is a bundled
  terminal component (0.1.92, ~/.local/share/strata/terminal/0.1.92) whose
  Python server launches the engine as a prebuilt component
  ("component:strata-q4-lite"). There is NO Strata source tree on the box and
  nothing of the engine is compiled here. Current box version: 0.2.40
  (the 0.2.42 evaluation is a separate queue item).
- What IS prepared on our side is data, not code: the prepared model pack
  for the suite model — ~/packs/qwen4-35b-a3b-custom-ud-q4km-local
  (tokenizer + pack), the prepared trunk GGUF and expert profile under
  ~/models/qwen4-35b-a3b/prepared/UD-Q4_K_M/qwen4-35b-a3b-custom-ud-q4km-local/
  (trunk40-UD-Q4_K_M.gguf, expert-profile-40x256.bin), and the launch config
  + run script in ~/.local/share/strata/install/
  (strata-qwen4-35b-a3b-custom-ud-q4km-local.json,
  run-qwen4-35b-a3b-custom-ud-q4km-local.sh). Suite pin: model id
  qwen4-35b-a3b-custom-ud-q4km-local, standalone server on :19101
  (three-engine-harness/suite.json).

Consequence for the tune test: there is no Strata compilation step for
-mtune=znver2 / -mprefer-vector-width=256 to act on. GCC tune flags cannot
be applied to a prebuilt binary, and the only host code in the loop is
upstream's bundled Python server glue, which we do not build and which is
not the engine's hot path.

A Strata tune test therefore CAN:
- Re-run the Strata harness legs (short / decode-at-depth / quality /
  needles per three-engine-harness) as the control column of the three-
  engine comparison, unchanged: same pack, same binary, same numbers
  expected within run noise (Dec 24 rows: short decode 38.6, soak 40.35
  cv 1.26%, decode at 128k 35.7, prefill at 128k 513.4, quality 5.0/6,
  needles PASS).
- Confirm the null hypothesis explicitly: Strata tok/s before vs after the
  llama/Magnitude tune changes should be identical within noise, because
  nothing on the Strata side was rebuilt. Any real movement would point at
  host state (CPU frequency, RAM, contention), not at the tune.

A Strata tune test CANNOT:
- Measure any effect of the Zen 1 tune flags on Strata. There is nothing
  on our side to rebuild with them.
- Say anything about how Strata's own codegen would respond to znver1 vs
  znver2 tuning. That question is only answerable by Strata's authors
  rebuilding their binary, which is outside this program.

Scope statement for the later lane: the Strata leg of the tune test is a
control re-run, not a tune A/B. Report it as "prebuilt binary, not
rebuildable on our side; legs re-run unchanged as control."

## Magnitude leg — host build identification and exact A/B commands

The build the tune test uses (verified on the box 2026-12-25):

- Repo: /data/src/magnitude-pascal, branch pascal-sm61, HEAD 5371cac
  (M13 build close; HEAD moves with the staircase, the tune lane must
  record the HEAD it actually used). Protected tree state at prep time:
  ` M APPROACH.md`, `?? .serena/` — not ours, never touch.
- Host build under test: the seismic-cuda crate's host test suite, the
  same one every M-stage gates on. Recorded fixture baseline (M12/M13
  reports, standing no-GPU protocol): `cargo test -p seismic-cuda` =
  113 passed / 0 failed / 3 ignored default, 114 / 0 / 3 with the
  `pascal-profile` feature. The suite is fixture-heavy host work (PTX
  emitter fixtures in ptx.rs, planning/costing fixtures): exactly the
  CPU-bound host code a tune change could move. seismic-cuda's build.rs
  compiles no C (it only stamps a formation-build identity), so the tune
  lever for this build is rustc's, not GCC's: RUSTFLAGS target-cpu.
  rustc 1.91.1 (rust-toolchain.toml) is stable-channel: `-Z tune-cpu`
  is nightly-only, so the stable proxy for the GCC experiment is
  `-C target-cpu=znver1` (baseline) vs `-C target-cpu=znver2`
  (candidate). Caveat to state in the results: target-cpu=znver2 also
  widens the allowed feature set (LLVM znver2 adds e.g. RDPID/WBNOINVD
  class features); the lane must verify the candidate test binary runs
  on the 1700X before timing it (it should: run the suite, a crash or
  SIGILL voids the leg and is itself the finding).

Exact commands for the tune lane (run on the box, quiet window, pinned;
do NOT run them in the prep task):

```sh
cd /data/src/magnitude-pascal
git rev-parse HEAD   # record in the results

# baseline build + run (separate target dir so the two builds never mix)
CARGO_TARGET_DIR=/data/src/magnitude-pascal/target-tune-base \
RUSTFLAGS="-C target-cpu=znver1" \
  cargo test -p seismic-cuda --release --no-run
CARGO_TARGET_DIR=/data/src/magnitude-pascal/target-tune-base \
RUSTFLAGS="-C target-cpu=znver1" \
  cargo test -p seismic-cuda --release --features pascal-profile --no-run

# candidate build + run
CARGO_TARGET_DIR=/data/src/magnitude-pascal/target-tune-znver2 \
RUSTFLAGS="-C target-cpu=znver2" \
  cargo test -p seismic-cuda --release --no-run
CARGO_TARGET_DIR=/data/src/magnitude-pascal/target-tune-znver2 \
RUSTFLAGS="-C target-cpu=znver2" \
  cargo test -p seismic-cuda --release --features pascal-profile --no-run

# timing protocol: for each of the 4 test binaries above, 5 runs each,
# pinned, median wall time; correctness gate first (counts must match
# the recorded fixtures: 113/0/3 default, 114/0/3 pascal-profile)
for bin in <each built seismic-cuda test binary>; do
  for i in 1 2 3 4 5; do
    /usr/bin/time -f "%e" env CUDA_VISIBLE_DEVICES= CUDA_CACHE_DISABLE=1 \
      taskset -c 2 "$bin" > /dev/null
  done
done
```

Notes for the lane:
- The standing host protocol env (CUDA_VISIBLE_DEVICES= CUDA_CACHE_DISABLE=1)
  applies to every run; these are host tests, no GPU work.
- Compare medians per binary, baseline vs candidate, default and
  pascal-profile separately. Report suite counts alongside times: a faster
  binary that changes a fixture count is a correctness event, not a win.
- Build time itself is also a legitimate secondary measure (rustc/LLVM
  host codegen is part of the host build); record each --no-run wall time.
- If target-cpu=znver2 will not run on Zen 1 hardware, fall back to
  documenting that and testing `-C target-cpu=znver1` vs the default
  (no RUSTFLAGS) build instead; do not reach for nightly flags without
  recording the toolchain change as part of the experiment.
