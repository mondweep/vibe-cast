// Minimal dense MLP forward pass, matching ruv-fann's dense-layers semantics.
// Weights are row-major [outputs][inputs]; act: 0 Linear, 1 ReLU, 2 Sigmoid, 3 Tanh.
#pragma once
#include <math.h>
typedef struct { int in, out; const float *w, *b; int act; float steep; } TinyLayer;
static inline void tiny_mlp_run(const TinyLayer *L, int n, const float *x, float *y, float *scratchA, float *scratchB) {
  const float *src = x; float *dst = scratchA;
  for (int l = 0; l < n; l++) {
    if (l == n - 1) dst = y;
    for (int o = 0; o < L[l].out; o++) {
      float s = L[l].b[o]; const float *w = L[l].w + o * L[l].in;
      for (int i = 0; i < L[l].in; i++) s += w[i] * src[i];
      switch (L[l].act) {
        case 1: s = s > 0 ? s : 0; break;
        case 2: s = 1.0f / (1.0f + expf(-L[l].steep * s)); break;
        case 3: s = tanhf(L[l].steep * s); break;
      }
      dst[o] = s;
    }
    src = dst; dst = (dst == scratchA) ? scratchB : scratchA;
  }
}
