// Host check: run the exported C model on the test set and compare with ruv-fann's WASM outputs.
#include <stdio.h>
#include <math.h>
#include "model_weights.h"
#include "testset.h"
int main(void) {
  float a[MODEL_MAX_WIDTH], b[MODEL_MAX_WIDTH], y[3]; double maxdiff = 0; int agree = 0, correct = 0;
  for (int k = 0; k < TEST_N; k++) {
    tiny_mlp_run(MODEL_LAYERS, MODEL_NUM_LAYERS, &TEST_X[k * 6], y, a, b);
    int c = 0, r = 0;
    for (int j = 0; j < 3; j++) { double d = fabs(y[j] - REF_Y[k * 3 + j]); if (d > maxdiff) maxdiff = d; if (y[j] > y[c]) c = j; if (REF_Y[k*3+j] > REF_Y[k*3+r]) r = j; }
    agree += (c == r); correct += (c == TEST_LABEL[k]);
  }
  printf("C float32 vs ruv-fann WASM float64: max abs diff %.2e, same class %d/%d, accuracy %d/%d, params %d\n", maxdiff, agree, TEST_N, correct, TEST_N, MODEL_PARAMS);
  return 0;
}
