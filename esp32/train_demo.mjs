// Train a tiny "which gesture?" classifier on synthetic accelerometer features with ruv-fann,
// save the model JSON and a test set with ruv-fann's own (float64 WASM) outputs.
import { loadRuntime } from 'ruv-fann'; import { writeFileSync } from 'node:fs';
const rt = await loadRuntime();
let seed = 42; const rnd = () => ((seed = (seed * 1103515245 + 12345) % 2 ** 31) / 2 ** 31);
const gauss = () => Math.sqrt(-2 * Math.log(rnd() + 1e-12)) * Math.cos(2 * Math.PI * rnd());
// 6 features: mean x,y,z and std-dev x,y,z over a window. 3 classes: still, shake, circle.
const proto = [[0, 0, 1, .02, .02, .02], [0, 0, 1, .9, .2, .2], [0, 0, 1, .5, .5, .1]];
function sample(c) { return proto[c].map((v, i) => v + gauss() * (i < 3 ? 0.15 : 0.18)); }
function make(n) { const X = [], Y = []; for (let k = 0; k < n; k++) { const c = k % 3; X.push(...sample(c)); Y.push(...[0, 1, 2].map(j => j === c ? 1 : 0)); } return { X, Y, n }; }
const tr = make(300), te = make(90);
const mk = (i, o, a) => ({ inputs: i, outputs: o, weights: Array.from({ length: i * o }, () => (rnd() * 2 - 1) * 0.5), bias: new Array(o).fill(0), activation: a, steepness: 1 });
let model = { schema: 'ruv-fann.dense-layers/1', layers: [mk(6, 12, 'ReLU'), mk(12, 3, 'Sigmoid')] };
let first;
for (let r = 0; r < 30; r++) { const res = rt.train(model, { inputs: Float64Array.from(tr.X), targets: Float64Array.from(tr.Y), rows: tr.n, epochs: 75, learningRate: 0.01, optimizer: 'adamw' }); first ??= res.initialLoss; model = res.model; if (r % 10 === 9) console.log(`round ${r}: mse ${res.initialLoss.toFixed(4)} -> ${res.finalLoss.toFixed(5)}`); }
const p = rt.prepare(model, { maxRows: te.n }); const out = p.predict(Float64Array.from(te.X), te.n); p.dispose();
let correct = 0; for (let k = 0; k < te.n; k++) { const row = [...out.slice(k * 3, k * 3 + 3)]; if (row.indexOf(Math.max(...row)) === k % 3) correct++; }
console.log(`held-out accuracy (ruv-fann WASM, float64): ${correct}/${te.n}`);
writeFileSync('model.json', JSON.stringify(model));
writeFileSync('testset.h', `#define TEST_N ${te.n}\nstatic const float TEST_X[] = {${te.X.map(v => Math.fround(v) + 'f').join(',')}};\nstatic const double REF_Y[] = {${[...out].join(',')}};\nstatic const int TEST_LABEL[] = {${Array.from({ length: te.n }, (_, k) => k % 3).join(',')}};\n`);
