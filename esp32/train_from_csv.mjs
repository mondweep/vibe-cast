// Train on real recordings: gestures.csv lines are "label,f1..f6" (label 0 still, 1 shake, 2 circle).
// Usage: node train_from_csv.mjs gestures.csv && node export_to_c.mjs model.json > esp32_gesture/model_weights.h
import { loadRuntime } from 'ruv-fann'; import { readFileSync, writeFileSync } from 'node:fs';
const rows = readFileSync(process.argv[2], 'utf8').trim().split('\n').map(l => l.split(',').map(Number));
for (let i = rows.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [rows[i], rows[j]] = [rows[j], rows[i]]; }
const cut = Math.floor(rows.length * 0.8), train = rows.slice(0, cut), test = rows.slice(cut);
const X = s => Float64Array.from(s.flatMap(r => r.slice(1))), Y = s => Float64Array.from(s.flatMap(r => [0, 1, 2].map(c => c === r[0] ? 1 : 0)));
const mk = (i, o, a) => ({ inputs: i, outputs: o, weights: Array.from({ length: i * o }, () => Math.random() - 0.5), bias: new Array(o).fill(0), activation: a, steepness: 1 });
let model = { schema: 'ruv-fann.dense-layers/1', layers: [mk(6, 12, 'ReLU'), mk(12, 3, 'Sigmoid')] };
const rt = await loadRuntime();
// ruv-fann caps work per call (~1e8 ops), so train in short chunks.
const epochs = Math.max(1, Math.min(1000, Math.floor(1e8 / (train.length * 4000 * 1.1))));
for (let r = 0; r < 40; r++) model = rt.train(model, { inputs: X(train), targets: Y(train), rows: train.length, epochs, learningRate: 0.01, optimizer: 'adamw' }).model;
const p = rt.prepare(model, { maxRows: Math.max(1, test.length) }); const out = p.predict(X(test), test.length); p.dispose();
let ok = 0; test.forEach((r, k) => { const o = [...out.slice(k * 3, k * 3 + 3)]; if (o.indexOf(Math.max(...o)) === r[0]) ok++; });
console.log(`held-out accuracy: ${ok}/${test.length}`); writeFileSync('model.json', JSON.stringify(model));
