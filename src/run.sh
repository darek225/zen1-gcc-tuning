#!/bin/bash
# ZEN1 Stage 2 runner — runs on the box, quiet-CPU discipline enforced.
set -u
cd ~/zen1-bench || exit 1
LOAD=$(awk '{print $1}' /proc/loadavg)
echo "load1=$LOAD"
awk -v l="$LOAD" 'BEGIN{exit !(l<1.5)}' || { echo "BOX LOADED - aborting run block"; exit 2; }
grep -m1 "cpu MHz" /proc/cpuinfo || true
gcc --version | head -1
BASE="-O3 -march=znver1 -ffast-math"
mkdir -p out
# TSVC variants
gcc $BASE -o out/tsvc_znver1 src/tsvc2.c src/common.c src/dummy.c -lm 2>out/tsvc_build.log
gcc $BASE -mprefer-vector-width=256 -o out/tsvc_vw256 src/tsvc2.c src/common.c src/dummy.c -lm 2>>out/tsvc_build.log
gcc $BASE -mtune=znver2 -o out/tsvc_tune2 src/tsvc2.c src/common.c src/dummy.c -lm 2>>out/tsvc_build.log
gcc $BASE -mtune=btver2 -o out/tsvc_tunebt src/tsvc2.c src/common.c src/dummy.c -lm 2>>out/tsvc_build.log
gcc $BASE -mtune=generic -o out/tsvc_tunegen src/tsvc2.c src/common.c src/dummy.c -lm 2>>out/tsvc_build.log
gcc $BASE -funroll-loops -o out/tsvc_unroll src/tsvc2.c src/common.c src/dummy.c -lm 2>>out/tsvc_build.log
# bench variants
gcc $BASE -o out/bench_znver1 src/bench.c -lm 2>out/bench_build.log
gcc $BASE -mprefer-vector-width=256 -o out/bench_vw256 src/bench.c -lm 2>>out/bench_build.log
gcc $BASE -mtune=znver2 -o out/bench_tune2 src/bench.c -lm 2>>out/bench_build.log
gcc $BASE -mavx256-split-unaligned-store -o out/bench_split src/bench.c -lm 2>>out/bench_build.log
gcc $BASE -mno-avx256-split-unaligned-store -o out/bench_nosplit src/bench.c -lm 2>>out/bench_build.log
gcc $BASE -fprefetch-loop-arrays -o out/bench_prefetch src/bench.c -lm 2>>out/bench_build.log
for U in 1 2 4 8; do gcc $BASE -DUNROLL=$U -o out/bench_u$U src/bench.c -lm 2>>out/bench_build.log; done
# codegen evidence
objdump -d out/bench_znver1 | grep -A40 "<dot16_c>:" | head -50 > out/dot16_c_znver1.asm
objdump -d out/bench_znver1 | grep -A40 "<dot8_c>:" | head -50 > out/dot8_c_znver1.asm
objdump -d out/bench_znver1 | grep -A60 "<fma_red>:" | head -70 > out/fma_red_znver1.asm
objdump -d out/bench_tune2 | grep -A60 "<fma_red>:" | head -70 > out/fma_red_tune2.asm
grep -c "vpmaddwd" out/dot16_c_znver1.asm | sed 's/^/pmaddwd_in_dot16_c=/' 
grep -c "vfmadd" out/fma_red_znver1.asm | sed 's/^/vfmadd_in_fma_red_znver1=/'
grep -c "vfmadd" out/fma_red_tune2.asm | sed 's/^/vfmadd_in_fma_red_tune2=/'
# runs, pinned to CPU 2
for v in znver1 vw256 tune2 tunebt tunegen unroll; do
  echo "=== TSVC $v ==="; taskset -c 2 ./out/tsvc_$v > out/tsvc_$v.txt 2>&1; tail -3 out/tsvc_$v.txt;
done
for v in znver1 vw256 tune2 split nosplit prefetch u1 u2 u4 u8; do
  echo "=== BENCH $v ==="; taskset -c 2 ./out/bench_$v > out/bench_$v.txt 2>&1; cat out/bench_$v.txt;
done
echo "RUN DONE"
