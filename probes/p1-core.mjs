// Probe ruv-fann core: README examples, reference cross-check, XOR training, limits, adversarial input.
import { loadRuntime, LIMITS } from 'ruv-fann';
const log = (...a) => console.log(...a);
const act = { Linear: x => x, Sigmoid: x => 1/(1+Math.exp(-2*x)), SigmoidS: x=>x, Tanh: Math.tanh, ReLU: x => Math.max(0,x) };
function refForward(model, x) { // FANN convention: sigmoid uses steepness*2? test both
  let v = x;
  for (const L of model.layers) {
    const out = [];
    for (let o = 0; o < L.outputs; o++) { let s = L.bias[o]; for (let i = 0; i < L.inputs; i++) s += L.weights[o*L.inputs+i]*v[i]; out.push(s); }
    v = out.map(s => ({Linear: s, ReLU: Math.max(0,s), Tanh: Math.tanh(L.steepness*s), Sigmoid: 1/(1+Math.exp(-L.steepness*s))})[L.activation]);
  }
  return v;
}
log('LIMITS', JSON.stringify(LIMITS));
for (const simd of [false, true]) {
  const rt = await loadRuntime({ simd });
  log('\n== backend', rt.backend);
  // 1. README quickstart
  const m = { schema:'ruv-fann.dense-layers/1', layers:[{inputs:1,outputs:1,weights:[2],bias:[1],activation:'Linear',steepness:1}] };
  const p = rt.prepare(m); log('quickstart y=2x+1 on 1,2,3 ->', [...p.predict(Float64Array.of(1,2,3))]); p.dispose();
  // 2. README training
  const r = rt.train({ schema:'ruv-fann.dense-layers/1', layers:[{inputs:1,outputs:1,weights:[0],bias:[0],activation:'Linear',steepness:1}] },
    { inputs: Float64Array.of(0,1,2,3), targets: Float64Array.of(0,2,4,6), rows:4, epochs:200, learningRate:0.05 });
  const t = rt.prepare(r.model); log('train y=2x: loss', r.initialLoss, '->', r.finalLoss, 'predict(4)=', t.predict(Float64Array.of(4))[0]); t.dispose();
  // 3. Random MLP vs independent JS reference, each activation
  let rng = 12345; const rnd = () => ((rng = (rng*1103515245+12345) % 2**31) / 2**31) * 2 - 1;
  for (const a of ['Linear','ReLU','Tanh','Sigmoid']) {
    const mk = (i,o,act) => ({inputs:i,outputs:o,weights:Array.from({length:i*o},rnd),bias:Array.from({length:o},rnd),activation:act,steepness:1});
    const mm = { schema:'ruv-fann.dense-layers/1', layers:[mk(4,8,a), mk(8,3,'Linear')] };
    const pp = rt.prepare(mm); let maxErr = 0;
    for (let k=0;k<50;k++){ const x=[rnd(),rnd(),rnd(),rnd()]; const y=pp.predict(Float64Array.from(x)); const ref=refForward(mm,x); for(let j=0;j<3;j++) maxErr=Math.max(maxErr,Math.abs(y[j]-ref[j])); }
    pp.dispose(); log(`ref cross-check ${a}: max |wasm-ref| over 50 inputs = ${maxErr.toExponential(2)}`);
  }
  // 4. Non-linear learning: XOR from random init, 2-4-1 tanh/sigmoid
  for (const opt of ['sgd','adamw']) {
    rng = 7; const mk = (i,o,act) => ({inputs:i,outputs:o,weights:Array.from({length:i*o},()=>rnd()*0.8),bias:Array.from({length:o},()=>0),activation:act,steepness:1});
    const init = { schema:'ruv-fann.dense-layers/1', layers:[mk(2,4,'Tanh'), mk(4,1,'Sigmoid')] };
    try {
      const rr = rt.train(init, { inputs: Float64Array.of(0,0,0,1,1,0,1,1), targets: Float64Array.of(0,1,1,0), rows:4, epochs:2000, learningRate: opt==='sgd'?0.5:0.05, optimizer: opt });
      const q = rt.prepare(rr.model); log(`XOR ${opt}: loss ${rr.initialLoss.toFixed(4)} -> ${rr.finalLoss.toFixed(5)}; out`, [...q.predict(Float64Array.of(0,0,0,1,1,0,1,1))].map(v=>v.toFixed(3))); q.dispose();
    } catch (e) { log(`XOR ${opt} error:`, e.message); }
  }
  // 5. Adversarial / validation
  const tries = {
    'NaN input': () => { const q=rt.prepare(m); try { return [...q.predict(Float64Array.of(NaN))]; } finally { q.dispose(); } },
    'Infinity weight': () => rt.prepare({ ...m, layers:[{...m.layers[0], weights:[Infinity]}] }),
    'wrong weight count': () => rt.prepare({ ...m, layers:[{...m.layers[0], weights:[1,2]}] }),
    'layer shape mismatch': () => rt.prepare({ schema:m.schema, layers:[{inputs:1,outputs:2,weights:[1,1],bias:[0,0],activation:'Linear',steepness:1},{inputs:3,outputs:1,weights:[1,1,1],bias:[0],activation:'Linear',steepness:1}] }),
    'unknown activation': () => rt.prepare({ ...m, layers:[{...m.layers[0], activation:'Gelu'}] }),
    'plain array input': () => { const q=rt.prepare(m); try { return q.predict([1,2]); } finally { q.dispose(); } },
    'use after dispose': () => { const q=rt.prepare(m); q.dispose(); return q.predict(Float64Array.of(1)); },
    'huge model (2000x2000)': () => rt.prepare({ schema:m.schema, layers:[{inputs:2000,outputs:2000,weights:new Array(4e6).fill(0),bias:new Array(2000).fill(0),activation:'Linear',steepness:1}] }),
    'training epochs over limit': () => rt.train(m, { inputs: Float64Array.of(1), targets: Float64Array.of(1), rows:1, epochs: LIMITS.maxEpochs+1, learningRate:0.1 }),
  };
  for (const [k,f] of Object.entries(tries)) { try { const out = f(); log(`adv ${k}: ACCEPTED ->`, Array.isArray(out)?out:typeof out); if (out?.dispose) out.dispose(); } catch(e) { log(`adv ${k}: rejected (${e.constructor.name}: ${e.message})`); } }
  // 6. Speed: 16-32-4 MLP, 128 rows batch
  rng=3; const mk = (i,o,act) => ({inputs:i,outputs:o,weights:Array.from({length:i*o},rnd),bias:Array.from({length:o},rnd),activation:act,steepness:1});
  const big = { schema:'ruv-fann.dense-layers/1', layers:[mk(16,32,'ReLU'), mk(32,4,'Linear')] };
  const pb = rt.prepare(big, {maxRows:128}); const xin = Float64Array.from({length:16*128},rnd); const out=new Float64Array(4*128);
  for (let i=0;i<200;i++) pb.predictInto(xin,out);
  const t0=performance.now(); const N=5000; for (let i=0;i<N;i++) pb.predictInto(xin,out); const dt=performance.now()-t0;
  log(`bench 16-32-4 ReLU, 128-row batch: ${(N*128/(dt/1000)/1e6).toFixed(2)} M rows/s`); pb.dispose();
}
