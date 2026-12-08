// XOR learning with chained 1000-epoch calls; what does an unknown activation name compute?
import { loadRuntime } from 'ruv-fann';
const rt = await loadRuntime();
for (const name of ['Gelu','relu','Sigmoid','SigmoidSymmetric','Banana','']) {
  try { const q = rt.prepare({schema:'ruv-fann.dense-layers/1',layers:[{inputs:1,outputs:1,weights:[1],bias:[0],activation:name,steepness:1}]});
    console.log(`activation "${name}": f(-2,-0.5,0.5,2) =`, [...q.predict(Float64Array.of(-2,-0.5,0.5,2))].map(v=>+v.toFixed(4))); q.dispose();
  } catch(e){ console.log(`activation "${name}": rejected ${e.message}`); }
}
let rng = 7; const rnd = () => ((rng = (rng*1103515245+12345) % 2**31) / 2**31) * 2 - 1;
const X = Float64Array.of(0,0,0,1,1,0,1,1), Y = Float64Array.of(0,1,1,0);
for (const opt of ['sgd','adamw']) for (const seed of [1,2,3,4,5]) {
  rng = seed*101; const mk = (i,o,a) => ({inputs:i,outputs:o,weights:Array.from({length:i*o},()=>rnd()),bias:Array.from({length:o},()=>rnd()*0.1),activation:a,steepness:1});
  let model = { schema:'ruv-fann.dense-layers/1', layers:[mk(2,4,'Tanh'), mk(4,1,'Sigmoid')] }; let first, last;
  for (let round=0; round<5; round++) { const r = rt.train(model,{inputs:X,targets:Y,rows:4,epochs:1000,learningRate:opt==='sgd'?1.0:0.05,optimizer:opt}); first ??= r.initialLoss; last = r.finalLoss; model = r.model; }
  const q = rt.prepare(model); const out=[...q.predict(X)]; q.dispose();
  const ok = out.map(v=>v>0.5?1:0).join('')==='0110';
  console.log(`XOR ${opt} seed ${seed}: mse ${first.toFixed(3)} -> ${last.toExponential(2)} out ${out.map(v=>v.toFixed(2)).join(',')} ${ok?'SOLVED':'not solved'}`);
}
