# PATCH 3 — WITHHELD after TSVC (decision 2026-12-25, do not submit)
======================================================================
Remove ZNVER1 from the X86_TUNE_AVX128_OPTIMAL mask in
gcc/config/i386/x86-tune.def. Evidence so far (targeted loops only):
-mprefer-vector-width=256 wins the int16 dot product by 22% and an
FMA reduction by 18% on a 1700X, ties stores/gather/sqrt, and loses
only the int8 dot product, which is a separate codegen gap (GCC never
emits PMADDUBSW for it under any tune we tried). The mask currently
groups znver1 with bdver and btver2. Submit only if the TSVC suite
runs in stage2/RESULTS.md confirm the direction across the full loop
set.

TSVC VERDICT (2026-12-25, full TSVC_2 suite, 151 loops, 6 variants,
quiet box; full numbers in ../stage2/RESULTS.md): the direction is
confirmed in aggregate but the patch does NOT earn inclusion as a
blanket mask removal.

  For: vw256 geomean 0.949 vs znver1 across all 151 loops (52 wins /
  28 losses outside a +/-3% band); the decision-relevant loops gain
  the most: s311 FP reduction 6.153 -> 3.076 s (2.0x), s451 dot
  product 1.723 -> 0.985 (1.75x), vdotr 6.164 -> 5.131 (1.2x; 2.0x
  under -mtune=znver2).

  Against: the scatter loop vas regresses 2.541 -> 13.171 s (5.2x)
  under the bare width preference (and under -mtune=generic, 13.203),
  though it is flat under -mtune=znver2 (2.536): the regression is an
  interaction of 256-bit preference with znver1/generic scatter
  costing, not width itself. The dependence-carrying loops
  s111/s112/s1112/s128 regress 1.7-2.3x under BOTH vw256 and tune2.

Disposition: STAYS WITHHELD. A mask removal that ships a 5.2x scatter
regression and ~2x dependence-loop regressions is not submittable on
this evidence. Path to earn it later: isolate the scatter costing
interaction (why does znver2 tune avoid the vas collapse at the same
vector width?) and the dependence-check vectorization cost on Zen 1,
then re-run TSVC. For our own builds the supported candidate remains
-mtune=znver2 (stage 3a), which takes the width wins without the
scatter collapse.
