# Zen 1 compiler tuning: what the cost model gets wrong, measured on a 1700X

Numbers are from our own runs on one machine. Nothing here is estimated.

## The setup

GCC's znver1 tuning has been in the tree since 2015. The commit that added it says the costs were copied from bdver4, AMD's Bulldozer-era part. A few entries got fixed over the years when someone had hardware and a reason to look. Most of it was never checked against a real Zen 1 chip.

We checked it. The machine is a Ryzen 7 1700X (Zen 1, family 17h) running at 3.9 GHz, GCC 13.3.0. Method: pull every znver1 cost entry and tune flag, compare each one against measured instruction data (uops.info, Agner Fog's tables, LLVM's Znver1 model), then measure the disputed ones directly on the chip with dependent-chain microbenchmarks and targeted loops. Full audit and raw results are in this repo.

## What is wrong

**The dot-product cost is off by 3x.** znver1_cost prices the vectorizer's dot-product pattern at a latency-throughput product of 1. The instruction it produces, VPMADDWD, measures latency 3 and throughput 1 on this chip. Product is 3. With the cost at 1 the vectorizer under-unrolls dot-product reductions. An int16 dot loop built with stock znver1 tuning runs 0.0505 ns per element. The same loop under znver2 tuning or with 256-bit vectors preferred runs 0.039. An intrinsics version with enough accumulator chains runs 0.035.

**Sqrt is priced too cheap.** The model says 10 cycles for scalar single-precision sqrt and 15 for double. Measured on the chip: about 14 and about 20 to 29 depending on operands. LLVM's model says 14 and 20. GCC is the outlier.

**The vectorizer sticks to 128-bit vectors on a chip that does fine with 256.** znver1 sits in the AVX128_OPTIMAL mask next to bdver and btver2, two older split-datapath designs. Forcing 256-bit preference won the dot product by 22% and an FMA reduction by 18% in our loops, and tied everything else except one case below.

**Under znver1 tuning, GCC does not contract a sum-of-squares reduction to FMA.** The main vector loop comes out as 128-bit multiply plus add. Under znver2 tuning the same source gets 256-bit code with FMA in the loop and runs twice as fast (0.097 vs 0.193 ns per element). Writing four accumulators by hand does not rescue it. The compiler re-merges them to what its cost model wants.

**GCC never emits PMADDUBSW for an int8 dot product.** Every tune and flag set we tried compiles it to widening converts plus PMADDWD. It runs 0.097 to 0.132 ns per element. The hand-written PMADDUBSW version runs 0.033. That is a 2.9x gap on the inner loop shape that quantized inference is built on. (ggml writes that loop with intrinsics by hand, so production code is not hurt. Compiler-generated code is.)

## What is not wrong

We expected more Bulldozer leftovers than we found. Most of the headline numbers were redone for Zen at some point and check out:

- FMA, multiply, and add costs match measured latencies exactly (5, 3/4, 3).
- Keeping gathers off is right. A hand-written VGATHERDPS loop lost to plain scalar indexed loads by about 50% on an irregular pattern. Zen 1 gathers are slow and the tune flags know it.
- Software prefetching off is right for irregular access. Turning it on made our gather loop 21% slower.
- The unaligned-store split inherited from the bdver group costs nothing measurable either way. Splitting and not splitting ran the same.
- Divide costs are high (the source calls them an upper bound, and they are: we measured 13 to 19 cycles where the model says 30 and 45), but nothing we ran shows that hurting a real loop.

One more entry deserves a footnote. In September 2025 the vectorizer unroll limit for znver1 and znver2 was set to 1 after a SPEC regression on Zen 2. The commit message says the author had no Zen hardware to test on. On our chip, dot-product throughput was still improving at 8 accumulator chains. One global limit for two different chips, set from one chip's regression, is the kind of thing this audit keeps finding.

## What we are doing with it

Two small patches to GCC's znver1 costs (dot product, sqrt) are drafted in this repo with the measurement tables. A third change, taking znver1 out of the 128-bit-preference mask, was tested against the full TSVC_2 suite (151 loops, six variants, quiet box) and is staying withheld: the suite confirms the direction in aggregate (geomean 0.949 for 256-bit preference; the reduction and dot-product loops gain up to 2x), but the scatter loop regresses 5.2x under the bare width preference and the dependence-carrying loops regress about 2x under both 256-bit variants. The numbers are in docs/RESULTS.md.

For our own builds: we rebuilt the production llama.cpp tree with -mtune=znver2 added over the native znver1 arch flags and ran the harness legs against the production binary on the same machine (Qwen4-35B-A3B UD-Q4_K_M, same CPU-MoE preset, quiet window, production legs re-run after a parallel lane's compile burst drained). Short-context decode came out at 28.9 vs 26.9 tok/s median of three runs (27.4/29.0/28.9 against 26.9/26.1/29.1), a small edge inside the run-to-run spread. Decode at 128k context was 25.2 vs 25.2 tok/s. Prefill at 128k was 174.8 vs 174.5 tok/s, and prefill at 8k, 32k, and 64k matched within 1% at every depth. The hot loops in ggml are hand-written intrinsics, so the tune flag has little to act on: on this workload it costs nothing, and it does not buy anything measurable either. The same experiment on the Magnitude host build (the seismic-cuda cargo test suite, RUSTFLAGS target-cpu znver1 vs znver2) changed no test result and no timing outside noise; one pair of clean builds took 173 s against 142 s, with the second build overlapping another lane's compile burst, so that gap is an upper bound rather than a measurement. Strata, the third engine in the comparison, is a prebuilt binary that cannot be rebuilt on our side; its short leg re-ran unchanged as a control. Full numbers for all three legs are in docs/TUNE-TEST-RESULTS.md.

## Reproduce it

Compiler: GCC 13.3.0. Flags per test and exact commands are in src/run.sh and docs/RESULTS.md. Latency chains use feedback that cannot collapse to a zero-operand fast path; the first version of the chain bench did collapse, and the numbers it produced were wrong in a way that looked plausible, which is worth knowing if you write your own.
