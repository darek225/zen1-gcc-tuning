# Stage 2 RESULTS — measured on the 1700X (aibox)

Date: 2026-12-24. Compiler: GCC 13.3.0 (Ubuntu 13.3.0-6ubuntu2~24.04.2). CPU frequency state during all runs: 3900 MHz (runtime trial state; /proc/cpuinfo read 3900.44). All runs pinned `taskset -c 2`, median of 7 (benches) or 9 (feedback chains). Raw outputs: `raw/bench_*.txt`, `raw/benchrun.log`, asm extracts in `raw/`.

Contention disclosure (Dec 24 runs): a second lane's llama-server (up to ~540% CPU on other cores) was active during the bench window. The bench tests are single-core, L1/L2-resident, and pinned; their cross-variant deltas are consistent across repeated medians and match the codegen differences in the disassembly, so the compute-bound results stand. The two memory-path tests (gather_L3, memcpy128) carried a contention caveat, resolved by the quiet re-runs of 2026-12-25 below: the gather verdict stands with corrected (lower) numbers, and the memcpy vw256 outlier is confirmed a contention artifact and retired. The TSVC full suite was run in the same quiet window (2026-12-25, see below). Stage 3a remains pending (held for a separate dispatch).

## Latency chains (feedback chains that cannot collapse to a fast path; 3.9 GHz, 0.2564 ns/cycle)

| Instruction | Measured chain | Implied latency | GCC znver1_cost | LLVM Znver1 | uops.info ZEN+ |
|---|---|---|---|---|---|
| VPMADDWD xmm | 1.44 ns incl. +1-cycle VPADDD feedback; zero-chain 0.79-0.80 ns | 3 (zero chain) to ~4.6 (feedback chain incl. add) | DOT_PROD lat×TP = **1** (master) | — | lat 3, TP 1.0 |
| VPMADDUBSW xmm | zero chain 1.05-1.06 ns | ~4 | (same DOT_PROD field) | — | lat 4, TP 1.0 |
| VFMADD xmm | zero chain 1.31 ns | ~5 | FMA cost 5 ✓ | 5 ✓ | lat 5, TP 0.5 |
| VSQRTPS xmm | 4.38 ns incl. +3-cycle VADDPS feedback | **~14** | SQRTSS **10** | 14 ✓ | TP 4.0 |
| VSQRTPD xmm | 8.13 ns incl. +3-cycle VADDPD feedback | **~29** (data-dependent, 20-29 range) | SQRTSD **15** | 20 | TP 8.0 |
| DIV r32 | 5.93 ns incl. imul(3)+add(1) feedback | ~19 (large dividends) | 30 ("upper bound" per source comment) | 25 | TP ~14 |
| DIV r64 | 4.40 ns incl. imul(3)+add(1) feedback | ~13 (narrowing operands; divider early-out) | 45 ("upper bound") | 41 | TP ~14 |

Verdicts: Audit row 1 CONFIRMED (PMADDWD latency×throughput is ≥3, the model says 1). Row 6 CONFIRMED (sqrt latencies ~14 / ~20-29 vs GCC's 10 / 15). Row 8 direction CONFIRMED (real divide latencies sit well under GCC's self-described upper bound; divide is data-dependent, so the fix is a record correction, not a perf claim).

## Targeted loops (ns per element, median; lower is better)

| Test | znver1 default | +vw256 | -mtune=znver2 | split | no-split | +prefetch |
|---|---|---|---|---|---|---|
| dot16_c (int16 dot, C) | 0.0505 | **0.0396** | **0.0392** | 0.0503 | 0.0488 | 0.0456 |
| dot8_c (int8 dot, C) | 0.0974 | 0.1323 | 0.1316 | 0.0979 | 0.0975 | 0.1010 |
| dot16_intrin (U4) | 0.0411 | 0.0359 | 0.0411 | 0.0411 | 0.0411 | 0.0419 |
| dot8_intrin (U4) | 0.0333 | 0.0335 | 0.0337 | 0.0335 | 0.0335 | 0.0335 |
| store_aligned | 0.0979 | 0.0944 | 0.0918 | 0.0976 | 0.0973 | 0.0838 |
| store_unaligned+1 | 0.1378 | 0.1377 | 0.1386 | 0.1382 | 0.1377 | 0.1381 |
| fma_red (sum of squares) | 0.1932 | 0.1591 | **0.0965** | 0.1952 | 0.1932 | 0.0496* |
| fma_red4_manual | 0.1926 | 0.1607 | 0.0964 | 0.1922 | 0.1923 | 0.0497* |
| sqrt_tp | 0.2488 | 0.2571 | 0.2461 | 0.2479 | 0.2493 | 0.2486 |
| gather_scalar_L3 † | 0.8246 | 0.8184 | 0.8219 | 0.8511 | 0.8319 | 0.9990 |
| gather_intrin_L3 † | 1.2522 | 1.2659 | 1.2493 | 1.2471 | 1.2555 | 1.2792 |
| memcpy128_loop † | 3.4521 | 4.7683† | 3.4839 | 3.5645 | 3.3887 | 3.4451 |

\* The prefetch binary's fma_red number is a codegen side effect, not a prefetch effect: inserting prefetches made GCC restructure the loop, and the restructured loop got FMA contraction plus more accumulators. Read it as further evidence about the znver1 default codegen, not about prefetching.
† Contention caveat (see header). The vw256 memcpy128 outlier (4.77) matches the u8 binary's identical outlier value and is treated as a contention artifact pending the quiet re-run.

Unroll sweep, intrinsics dot products (accumulators U): dot16_intrin U1 0.0479, U2 0.0490, U4 0.0411, U8 **0.0349** (still improving at 8 chains; each chain is PMADDWD lat 3 + VPADDD lat 1). dot8_intrin saturates by U2 (0.0334).

## Findings per audit row

1. **DOT_PROD cost (row 1): CONFIRMED WRONG.** Measured PMADDWD latency 3, TP 1 → the latency×throughput product the vectorizer's unroll heuristic consumes is 3, not 1. On the C int16 dot product, GCC's znver1 codegen (128-bit, one VPMADDWD in the loop) runs 0.0505 ns/elem vs 0.0392-0.0396 under znver2 tune or 256-bit vector preference (-22%).
2. **AVX128_OPTIMAL (row 2): CONFIRMED COSTLY.** 256-bit preference wins dot16_c by 22% and fma_red by 18%, ties stores/gather/sqrt, and loses only dot8_c (see row 11). The mask groups znver1 with bdver/btver; on Zen 1 hardware the 256-bit path is the better default for these loop shapes.
3. **Unaligned store split (row 3): NO MEASURABLE EFFECT.** split 0.1382 vs no-split 0.1377 on within-line unaligned 256-bit stores (the ~40% gap vs aligned stores exists under both). The bdver-group exclusion is not costing anything measurable here; it is also not helping. Record-only.
4. **FMA chains / contraction (row 4): CONFIRMED AS A CODEGEN GAP, mechanism broader than the one flag.** Under znver1 tuning, GCC's main vector loop for a sum-of-squares reduction is 128-bit VMULPS+VADDPS with no FMA contraction (disassembly in raw/fma_red_znver1.asm); under -mtune=znver2 the same source gets ymm code and VFMADD in the loop, and runs 2.0x faster (0.0965 vs 0.1932). Manual 4-accumulator source does not rescue znver1 (0.1926): GCC re-merges the chains to its preferred width. Whether AVOID_256FMA_CHAINS alone explains it cannot be isolated by CLI (no direct knob); the patch draft therefore does not claim that flag.
5. **vect_unroll_limit (row 5): NOT DIRECTLY TESTABLE on GCC 13.3** (the field does not exist in GCC 13's struct). Proxy evidence: the intrinsics unroll sweep shows dot-product throughput still improving at 8 accumulator chains on this hardware, i.e. unrolling headroom is real on znver1 for the shapes the Sep 2025 change restricts. Completed 2026-12-25 by the TSVC -funroll-loops variant (see TSVC section below): geomean 0.954, 65 wins / 14 losses, but the worst total wall time of any variant because s2233 and s2102 regress 2.1x / 1.7x. Mixed by loop, as predicted; no global setting is right in both directions.
6. **Sqrt costs (row 6): CONFIRMED WRONG.** See latency table: ~14 / ~20-29 measured vs 10 / 15 in the model.
7. **Gather (row 7): SCALARIZATION CONFIRMED RIGHT.** Hand-written VGATHERDPS loop 1.25 ns/elem vs scalar indexed loads 0.82 ns/elem on an L3-resident irregular pattern: gathers lose by ~52% on Zen 1. The cost entry's numbers are DPD-calibrated and wrong for DPS, but the tune flags keep the vectorizer from gathering anyway. No patch; writeup note.
8. **Divide costs (row 8): DIRECTION CONFIRMED.** Measured latencies (~19 r32, ~13-19 r64 on realistic operands) sit well under GCC's 30/45, which the source itself labels an upper bound. Record-correctness item for the writeup.
9. **Verbatim bdver entries (row 9): NO PERF SIGNAL.** memcpy128 is flat across znver1/znver2 tunes within contention noise (3.39-3.56, outliers excluded). Nothing to patch on this evidence.
10. **Software prefetching (row 10): OFF DEFAULT CONFIRMED RIGHT for the irregular case.** -fprefetch-loop-arrays made gather_scalar_L3 worse (0.9990 vs 0.8246, +21%): prefetches into random L3 lines pollute more than they help on this pattern.
11. **NEW FINDING (not in the audit): GCC never emits PMADDUBSW for the int8 dot product.** Under every tune/flag variant tried, the C int8 dot loop is compiled to widening converts (VPMOVSXBW/VPMOVZXBW) + PMADDWD, running 0.097-0.132 ns/elem, while a hand-written PMADDUBSW version runs 0.0333: GCC leaves ~2.9x on the table for the exact inner loop ggml runs for Q8 dot products (ggml itself uses hand intrinsics, so this is a compiler-gap note for the writeup, not a production issue for us).

## Stage 3a candidate (pending quiet window)

Flags to A/B on a TEST build of the production llama.cpp tree: `-mtune=znver2` appended after the build's native arch flags (arch stays znver1; only the tune changes), with `-mprefer-vector-width=256` as the narrower alternative. Expected transfer: autovectorized CPU-side rows (quantize/dequantize-shaped, FMA reductions) gain; hand-intrinsics vec_dot kernels are flag-immune; the dot8_c regression does not transfer (ggml's Q8 dot is intrinsics, and its measured intrinsics row is flat across all variants). A/B protocol: same quiet window, production binary vs test binary, short-context and 128k tok/s, median of 3 runs each, GPU free.

## TSVC_2 full suite (quiet window, 2026-12-25)

Run 2026-12-25 03:16-03:50 ET on the same box, GCC 13.3.0, 3900 MHz (3899.7 read at run start), each variant pinned `taskset -c 2`, single run per variant (TSVC self-times each loop over its full iteration count; wall times below). Load conditions: load1 was 0.27 before the first run and 0.43-1.17 at each variant start, the ~1.0 being the pinned run itself; the only other activity was a light read-only spec lane. No llama-server contention (contrast the Dec 24 bench window). All 151 loops ran under every variant; raw outputs in `raw/tsvc_<variant>.txt`, wall times in `raw/tsvc_<variant>.time`, full log `raw/quiet_run.log`. Checksums: 29 of 151 loops differ across variants, all in reduction loops where -ffast-math reassociation changes summation order; values agree to 4-5 significant digits (e.g. vdotr 1.644824 vs 1.644861). No wild checksum anywhere: no miscompilation signal.

Suite wall time (lower is better) and per-loop geomean vs znver1 (all 151 loops; wins/losses counted outside a ±3% band):

| Variant | Wall (s) | Geomean vs znver1 | Wins | Losses |
|---|---|---|---|---|
| znver1 (baseline) | 353.01 | 1.000 | — | — |
| vw256 (-mprefer-vector-width=256) | 337.99 | 0.949 | 52 | 28 |
| tune2 (-mtune=znver2) | 323.86 | 0.933 | 52 | 26 |
| tunebt (-mtune=btver2) | 342.47 | 0.977 | 36 | 44 |
| tunegen (-mtune=generic) | 337.27 | 0.955 | 55 | 27 |
| unroll (znver1 + -funroll-loops) | 371.11 | 0.954 | 65 | 14 |

Decision-relevant loops (seconds, TSVC's own timing):

| Loop | Shape | znver1 | vw256 | tune2 | tunebt | tunegen | unroll |
|---|---|---|---|---|---|---|---|
| s311 | FP reduction (FMA-chain shape, audit row 4) | 6.153 | 3.076 | 3.076 | 1.547 | 3.076 | 6.150 |
| vdotr | FP dot product reduction | 6.164 | 5.131 | 3.089 | 2.769 | 3.087 | 6.155 |
| s451 | FP dot product | 1.723 | 0.985 | 1.002 | 1.705 | 0.987 | 1.686 |
| s1113 | vectorized loop (row 2 set) | 3.298 | 2.471 | 2.480 | 2.471 | 2.471 | 2.470 |
| s131 | loop with dependence breaking | 2.408 | 1.728 | 1.768 | 2.275 | 1.730 | 1.769 |
| s4112 | indexed gather load (audit row 7 shape) | 1.063 | 1.054 | 1.053 | 2.683 | 1.053 | 1.056 |
| s261 | sqrt-throughput shape (audit row 6) | 2.473 | 2.481 | 2.474 | 2.476 | 2.480 | 2.479 |
| vas | scatter (a[ip[i]] = b[i]) | 2.541 | 13.171 | 2.536 | 2.636 | 13.203 | 2.642 |
| s111 / s112 / s1112 / s128 | dependence-carrying loops | 1.051 / 1.628 / 1.240 / 1.293 | 2.094 / 3.702 / 2.469 / 2.149 | same as vw256 | ~znver1 | same as vw256 | ~znver1 or better |

Read of the suite:

- The 256-bit direction is confirmed in aggregate: vw256 geomean 0.949, tune2 0.933, and the loops this program cares about (reductions, dot products) gain the most (s311 2.0x, s451 1.75x, vdotr 1.2x under vw256 and 2.0x under tune2). btver2 tuning is NOT a substitute: it wins the reductions outright (s311 4.0x) but loses the gather-shaped loops by ~2.5x and posts the most losses overall.
- The regressions are real and were invisible to the targeted loops. The scatter loop vas collapses 5.2x under the bare width preference (vw256) and under generic tuning, but is flat under tune2: the regression is an interaction between 256-bit preference and znver1/generic scatter costing, not vector width itself. The dependence-carrying loops s111/s112/s1112/s128 regress 1.7-2.3x under both vw256 and tune2 (256-bit vectorization with runtime dependence checks does not pay on those shapes on Zen 1).
- Unroll (row 5 proxy): geomean 0.954 with the most wins (65) and fewest losses (14) of any variant, but the worst total wall time, because two large loops regress hard (s2233 10.15 -> 21.51 s, s2102 4.04 -> 6.86 s). Unrolling is worth a lot on most loops and is actively harmful on a few big ones: exactly the "mixed by loop" outcome the audit predicted, and evidence against any single global unroll setting in either direction.

## Quiet re-runs of the contention-caveat rows (2026-12-25, same window)

Same bench binary protocol as Dec 24 (median of reps, pinned to CPU 2), load ~1.0 (own run only):

| Row | Variant | Contended (Dec 24) | Quiet (Dec 25) |
|---|---|---|---|
| gather_scalar_L3 | znver1 | 0.8246 † | **0.5877** |
| gather_scalar_L3 | vw256 / tune2 / split / nosplit | 0.8184 / 0.8219 / 0.8511 / 0.8319 † | 0.5817 / 0.5800 / 0.5911 / 0.5869 |
| gather_scalar_L3 | prefetch | 0.9990 † | 0.6611 |
| gather_intrin_L3 | znver1 | 1.2522 † | **0.8813** |
| gather_intrin_L3 | vw256 / tune2 / split / nosplit / prefetch | 1.2659 / 1.2493 / 1.2471 / 1.2555 / 1.2792 † | 0.8648 / 0.8672 / 0.8705 / 0.8734 / 0.8693 |
| memcpy128_loop | znver1 | 3.4521 † | **3.4521** |
| memcpy128_loop | vw256 | 4.7683 † (outlier) | **3.4668** |
| memcpy128_loop | tune2 / split / nosplit / prefetch | 3.4839 / 3.5645 / 3.3887 / 3.4451 † | 3.4790 / 3.4817 / 3.4692 / 3.4399 |

Caveat dispositions:

- **Gather rows: caveat RETIRED, verdict CONFIRMED with corrected numbers.** Contention inflated both gather rows by ~40%. Quiet: scalar indexed loads 0.5877 ns/elem vs hand VGATHERDPS 0.8813: gathers still lose by 50% on Zen 1 (row 7 stands). Prefetch on the irregular pattern is still worse (0.6611 vs 0.5877, +12.5%; row 10 stands, smaller margin than the contended +21%).
- **memcpy128: caveat RETIRED.** The vw256 4.7683 outlier does not reproduce on the quiet box (3.4668); it was a contention artifact, as suspected. All variants sit in 3.44-3.48: memcpy is flat across tunes (row 9 stands, no perf signal).

## Patch 3 disposition (from the TSVC evidence)

Patch 3 (remove ZNVER1 from X86_TUNE_AVX128_OPTIMAL) **stays withheld**. The suite confirms the direction in aggregate (vw256 geomean 0.949; the reduction and dot-product loops gain up to 2.0x), but a blanket mask removal is not justified while the same suite shows a 5.2x scatter regression under the bare width preference and 1.7-2.3x regressions on dependence-carrying loops under both vw256 and tune2. What the evidence does support today: -mtune=znver2 as our own build candidate (stage 3a; it captures the width wins without the scatter collapse), and an upstream patch only after the scatter/dependence interaction is understood. Full text in stage3/GCC-PATCHES-DRAFT.md.

## Pending

- Stage 3a test build + tok/s A/B as specified above (held for a separate dispatch; GPU legs).
- Three-engine tune test (llama A/B, Magnitude host build, Strata scope): prep notes in stage3/TUNE-TEST-PREP.md.
