// Convert a ruv-fann dense-layers JSON model into a C header (float32) for ESP32/Arduino.
// Usage: node export_to_c.mjs model.json > model_weights.h
import { readFileSync } from 'node:fs';
const m = JSON.parse(readFileSync(process.argv[2], 'utf8'));
const ACT = { Linear: 0, ReLU: 1, Sigmoid: 2, Tanh: 3, SigmoidSymmetric: 3 };
let out = `// Generated from ruv-fann dense-layers model. ${m.layers.length} layers.\n#pragma once\n#include "tiny_mlp.h"\n`;
let params = 0, widest = 0;
m.layers.forEach((L, i) => {
  if (!(L.activation in ACT)) throw new Error('unsupported activation ' + L.activation);
  params += L.weights.length + L.bias.length; widest = Math.max(widest, L.inputs, L.outputs);
  const f = a => a.map(v => Math.fround(v).toPrecision(9) + 'f').join(', ');
  out += `static const float L${i}_W[${L.weights.length}] = { ${f(L.weights)} };\nstatic const float L${i}_B[${L.bias.length}] = { ${f(L.bias)} };\n`;
});
out += `static const TinyLayer MODEL_LAYERS[${m.layers.length}] = {\n` + m.layers.map((L, i) =>
  `  { ${L.inputs}, ${L.outputs}, L${i}_W, L${i}_B, ${ACT[L.activation]}, ${Number(L.steepness ?? 1).toPrecision(9)}f }`).join(',\n') + `\n};\n`;
out += `#define MODEL_NUM_LAYERS ${m.layers.length}\n#define MODEL_MAX_WIDTH ${widest}\n#define MODEL_PARAMS ${params} // ${params * 4} bytes of flash\n`;
process.stdout.write(out);
