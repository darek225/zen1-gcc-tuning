// ZEN1-COMPILER Stage 2 targeted benchmarks.
// Each test prints: name, median ns per unit over REPS runs.
// Compile variants change codegen; latency chains are inline asm (flag-independent).
#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <time.h>
#include <immintrin.h>

#define REPS 7
static double now_ns(void){ struct timespec ts; clock_gettime(CLOCK_MONOTONIC,&ts); return ts.tv_sec*1e9+ts.tv_nsec; }
static double med(double*a,int n){ for(int i=0;i<n;i++)for(int j=i+1;j<n;j++)if(a[j]<a[i]){double t=a[i];a[i]=a[j];a[j]=t;} return a[n/2]; }
static volatile double sink_d; static volatile int64_t sink_i;

#define BENCH(name, unit_div, body) do{ double r[REPS]; for(int q=0;q<REPS;q++){ double t0=now_ns(); body; double t1=now_ns(); r[q]=(t1-t0)/(unit_div); } printf("%-28s %10.4f ns/unit\n", name, med(r,REPS)); }while(0)

// ---------- dot products (C versions: what GCC chooses) ----------
__attribute__((noinline)) int32_t dot16_c(const int16_t*a,const int16_t*b,int n){
  int32_t s=0; for(int i=0;i<n;i++) s += (int32_t)a[i]*b[i]; return s; }
__attribute__((noinline)) int32_t dot8_c(const uint8_t*a,const int8_t*b,int n){
  int32_t s=0; for(int i=0;i<n;i++) s += (int32_t)a[i]*b[i]; return s; }

// ---------- dot products (intrinsics: hardware saturation, unroll sweep) ----------
#ifndef UNROLL
#define UNROLL 4
#endif
__attribute__((noinline)) int32_t dot16_intrin(const int16_t*a,const int16_t*b,int n){
  __m128i acc[UNROLL]; for(int u=0;u<UNROLL;u++) acc[u]=_mm_setzero_si128();
  int i=0;
  for(;i+8*UNROLL<=n;i+=8*UNROLL)
    for(int u=0;u<UNROLL;u++)
      acc[u]=_mm_add_epi32(acc[u],_mm_madd_epi16(_mm_loadu_si128((const __m128i*)(a+i+8*u)),_mm_loadu_si128((const __m128i*)(b+i+8*u))));
  __m128i s=acc[0]; for(int u=1;u<UNROLL;u++) s=_mm_add_epi32(s,acc[u]);
  int32_t out[4]; _mm_storeu_si128((__m128i*)out,s);
  int32_t r=out[0]+out[1]+out[2]+out[3];
  for(;i<n;i++) r+=(int32_t)a[i]*b[i];
  return r; }
__attribute__((noinline)) int32_t dot8_intrin(const uint8_t*a,const int8_t*b,int n){
  __m128i acc[UNROLL]; for(int u=0;u<UNROLL;u++) acc[u]=_mm_setzero_si128();
  __m128i ones=_mm_set1_epi16(1);
  int i=0;
  for(;i+16*UNROLL<=n;i+=16*UNROLL)
    for(int u=0;u<UNROLL;u++){
      __m128i x=_mm_maddubs_epi16(_mm_loadu_si128((const __m128i*)(a+i+16*u)),_mm_loadu_si128((const __m128i*)(b+i+16*u)));
      acc[u]=_mm_add_epi32(acc[u],_mm_madd_epi16(x,ones)); }
  __m128i s=acc[0]; for(int u=1;u<UNROLL;u++) s=_mm_add_epi32(s,acc[u]);
  int32_t out[4]; _mm_storeu_si128((__m128i*)out,s);
  int32_t r=out[0]+out[1]+out[2]+out[3];
  for(;i<n;i++) r+=(int32_t)a[i]*b[i];
  return r; }

// ---------- stores ----------
__attribute__((noinline)) void store_copy(float*d,const float*s,int n){ for(int i=0;i<n;i++) d[i]=s[i]; }

// ---------- FMA reduction ----------
__attribute__((noinline)) float fma_red(const float*a,int n){ float s=0.f; for(int i=0;i<n;i++) s+=a[i]*a[i]; return s; }
__attribute__((noinline)) float fma_red4(const float*a,int n){ float s0=0,s1=0,s2=0,s3=0; for(int i=0;i<n;i+=4){ s0+=a[i]*a[i]; s1+=a[i+1]*a[i+1]; s2+=a[i+2]*a[i+2]; s3+=a[i+3]*a[i+3]; } return s0+s1+s2+s3; }

// ---------- irregular gather (scalar) ----------
__attribute__((noinline)) float gather_scalar(const float*a,const int*idx,int n){ float s=0; for(int i=0;i<n;i++) s+=a[idx[i]]; return s; }
__attribute__((noinline)) float gather_intrin(const float*a,const int*idx,int n){
  __m256 s=_mm256_setzero_ps(); int i=0;
  for(;i+8<=n;i+=8){ __m256i ix=_mm256_loadu_si256((const __m256i*)(idx+i)); s=_mm256_add_ps(s,_mm256_i32gather_ps(a,ix,4)); }
  float out[8]; _mm256_storeu_ps(out,s); float r=0; for(int k=0;k<8;k++) r+=out[k];
  for(;i<n;i++) r+=a[idx[i]]; return r; }

// ---------- sqrt throughput ----------
__attribute__((noinline)) void sqrt_tp(float*a,int n){ for(int i=0;i<n;i++) a[i]=__builtin_sqrtf(a[i]); }

// ---------- memcpy medium ----------
__attribute__((noinline)) void memcpy_loop(char*d,const char*s,int n,int sz){
  for(int i=0;i<n;i++){ __builtin_memcpy(d,s,128); d+=sz; s+=sz; } }

// ---------- asm latency chains ----------
static double chain(const char*which,int iters){
  double r[REPS];
  for(int q=0;q<REPS;q++){ double t0=now_ns();
    if(!strcmp(which,"sqrtps")){ __asm__ volatile(
      "mov $1000, %%ecx\n\t" "vxorps %%xmm0,%%xmm0,%%xmm0\n\t" "vaddps %%xmm0,%%xmm0,%%xmm0\n\t"
      "1: vsqrtps %%xmm0, %%xmm0\n\t" "dec %%ecx\n\t" "jnz 1b\n\t" :::"ecx","xmm0","cc"); }
    else if(!strcmp(which,"sqrtpd")){ __asm__ volatile(
      "mov $1000, %%ecx\n\t" "vxorpd %%xmm0,%%xmm0,%%xmm0\n\t" "vaddpd %%xmm0,%%xmm0,%%xmm0\n\t"
      "1: vsqrtpd %%xmm0, %%xmm0\n\t" "dec %%ecx\n\t" "jnz 1b\n\t" :::"ecx","xmm0","cc"); }
    else if(!strcmp(which,"pmaddwd")){ __asm__ volatile(
      "mov $1000, %%ecx\n\t" "vpxor %%xmm0,%%xmm0,%%xmm0\n\t" "vpaddd %%xmm0,%%xmm0,%%xmm0\n\t"
      "1: vpmaddwd %%xmm0, %%xmm0, %%xmm0\n\t" "dec %%ecx\n\t" "jnz 1b\n\t" :::"ecx","xmm0","cc"); }
    else if(!strcmp(which,"pmaddubsw")){ __asm__ volatile(
      "mov $1000, %%ecx\n\t" "vpxor %%xmm0,%%xmm0,%%xmm0\n\t" "vpaddb %%xmm0,%%xmm0,%%xmm0\n\t"
      "1: vpmaddubsw %%xmm0, %%xmm0, %%xmm0\n\t" "dec %%ecx\n\t" "jnz 1b\n\t" :::"ecx","xmm0","cc"); }
    else if(!strcmp(which,"fma")){ __asm__ volatile(
      "mov $1000, %%ecx\n\t" "vxorps %%xmm0,%%xmm0,%%xmm0\n\t" "vxorps %%xmm1,%%xmm1,%%xmm1\n\t" "vaddps %%xmm1,%%xmm1,%%xmm1\n\t"
      "1: vfmadd132ps %%xmm1, %%xmm1, %%xmm0\n\t" "dec %%ecx\n\t" "jnz 1b\n\t" :::"ecx","xmm0","xmm1","cc"); }
    else if(!strcmp(which,"div32")){ __asm__ volatile(
      "mov $1000, %%ecx\n\t" "mov $123456789, %%eax\n\t" "mov $97, %%ebx\n\t"
      "1: xor %%edx, %%edx\n\t" "div %%ebx\n\t" "inc %%eax\n\t" "dec %%ecx\n\t" "jnz 1b\n\t" :::"eax","ebx","ecx","edx","cc"); }
    else if(!strcmp(which,"div64")){ __asm__ volatile(
      "mov $1000, %%ecx\n\t" "mov $123456789, %%rax\n\t" "mov $97, %%rbx\n\t"
      "1: xor %%edx, %%edx\n\t" "div %%rbx\n\t" "inc %%rax\n\t" "dec %%ecx\n\t" "jnz 1b\n\t" :::"rax","rbx","rcx","rdx","cc"); }
    else if(!strcmp(which,"gather")){ /* placeholder, timed in main via gather_intrin */ }
    double t1=now_ns(); r[q]=(t1-t0)/1000.0; (void)iters; }
  return med(r,REPS); }

int main(void){
  setvbuf(stdout, NULL, _IOLBF, 0);
  const int N=8192;
  int16_t*a16=malloc(N*2), *b16=malloc(N*2);
  uint8_t*a8=malloc(N); int8_t*b8=malloc(N);
  float*fa=malloc((N+64)*4), *fb=malloc((N+64)*4);
  for(int i=0;i<N;i++){ a16[i]=(i*7)%100-50; b16[i]=(i*13)%100-50; a8[i]=i%97; b8[i]=(i%89)-44; fa[i]=0.5f+(i%50)*0.01f; fb[i]=1.0f+(i%30)*0.02f; }
  const int R=2000;
  BENCH("dot16_c", (double)N*R, { for(int r2=0;r2<R;r2++) sink_i+=dot16_c(a16,b16,N); });
  BENCH("dot8_c", (double)N*R, { for(int r2=0;r2<R;r2++) sink_i+=dot8_c(a8,b8,N); });
  BENCH("dot16_intrin", (double)N*R, { for(int r2=0;r2<R;r2++) sink_i+=dot16_intrin(a16,b16,N); });
  BENCH("dot8_intrin", (double)N*R, { for(int r2=0;r2<R;r2++) sink_i+=dot8_intrin(a8,b8,N); });
  BENCH("store_aligned", (double)N*R, { for(int r2=0;r2<R;r2++) store_copy(fa,fb,N); });
  volatile int off=1;
  BENCH("store_unaligned+1", (double)N*R, { for(int r2=0;r2<R;r2++) store_copy(fa+off,fb,N); });
  BENCH("fma_red", (double)N*R, { for(int r2=0;r2<R;r2++) sink_d+=fma_red(fa,N); });
  BENCH("fma_red4_manual", (double)N*R, { for(int r2=0;r2<R;r2++) sink_d+=fma_red4(fa,N); });
  BENCH("sqrt_tp", (double)N*R, { for(int r2=0;r2<R;r2++){ sqrt_tp(fb,N); } });
  const int GN=1<<18; float*ga=malloc(GN*4); int*gi=malloc(GN*4);
  for(int i=0;i<GN;i++){ ga[i]=i*0.001f; gi[i]=(int)(((uint32_t)i*2654435761u)>>8)%GN; }
  const int GR=200;
  BENCH("gather_scalar_L3", (double)GN*GR, { for(int r2=0;r2<GR;r2++) sink_d+=gather_scalar(ga,gi,GN); });
  BENCH("gather_intrin_L3", (double)GN*GR, { for(int r2=0;r2<GR;r2++) sink_d+=gather_intrin(ga,gi,GN); });
  static char msrc[1<<20], mdst[1<<20];
  BENCH("memcpy128_loop", 4096.0, { memcpy_loop(mdst,msrc,4096,128); });
  printf("%-28s %10.4f ns/chain-iter\n","lat_sqrtps_xmm", chain("sqrtps",0));
  printf("%-28s %10.4f ns/chain-iter\n","lat_sqrtpd_xmm", chain("sqrtpd",0));
  printf("%-28s %10.4f ns/chain-iter\n","lat_pmaddwd_xmm", chain("pmaddwd",0));
  printf("%-28s %10.4f ns/chain-iter\n","lat_pmaddubsw_xmm", chain("pmaddubsw",0));
  printf("%-28s %10.4f ns/chain-iter\n","lat_fma_xmm", chain("fma",0));
  printf("%-28s %10.4f ns/chain-iter\n","lat_div32", chain("div32",0));
  printf("%-28s %10.4f ns/chain-iter\n","lat_div64", chain("div64",0));
  printf("sink %lld %f\n",(long long)sink_i,sink_d);
  return 0; }
