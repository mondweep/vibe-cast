// Independent Iris check (my own protocol, not the repo's harness): 5 random stratified 70/30 splits,
// standardise on training rows, 4-8-3 Tanh->Sigmoid MLP trained with ruv-fann AdamW.
import { loadRuntime } from 'ruv-fann'; import { readFileSync } from 'node:fs';
const labels = ['Iris-setosa','Iris-versicolor','Iris-virginica'];
const rows = readFileSync(process.argv[2],'utf8').trim().split(/\r?\n/).map(l => { const c=l.split(','); return { x:c.slice(0,4).map(Number), y:labels.indexOf(c[4]) }; });
const rt = await loadRuntime(); const accs = [];
for (const seed of [1,2,3,4,5]) {
  let s = seed; const r = () => ((s = (Math.imul(1664525, s) + 1013904223) >>> 0) / 4294967296);
  const tr=[], te=[]; for (let c=0;c<3;c++){ const g=rows.filter(q=>q.y===c).map(q=>[r(),q]).sort((a,b)=>a[0]-b[0]).map(p=>p[1]); tr.push(...g.slice(0,35)); te.push(...g.slice(35)); }
  const mu=[0,1,2,3].map(j=>tr.reduce((a,q)=>a+q.x[j],0)/tr.length), sd=[0,1,2,3].map(j=>Math.sqrt(tr.reduce((a,q)=>a+(q.x[j]-mu[j])**2,0)/tr.length));
  const X=set=>Float64Array.from(set.flatMap(q=>q.x.map((v,j)=>(v-mu[j])/sd[j]))), Y=set=>Float64Array.from(set.flatMap(q=>[0,1,2].map(c=>c===q.y?1:0)));
  const mk=(i,o,a)=>({inputs:i,outputs:o,weights:Array.from({length:i*o},()=>(r()*2-1)*0.7),bias:new Array(o).fill(0),activation:a,steepness:1});
  let m={schema:'ruv-fann.dense-layers/1',layers:[mk(4,8,'Tanh'),mk(8,3,'Sigmoid')]};
  for (let k=0;k<10;k++) m=rt.train(m,{inputs:X(tr),targets:Y(tr),rows:tr.length,epochs:150,learningRate:0.01,optimizer:'adamw'}).model;
  const p=rt.prepare(m,{maxRows:te.length}); const o=p.predict(X(te),te.length); p.dispose();
  let ok=0; te.forEach((q,k)=>{const v=[...o.slice(k*3,k*3+3)]; if(v.indexOf(Math.max(...v))===q.y) ok++;});
  accs.push(ok/te.length); console.log(`split ${seed}: ${ok}/${te.length}`);
}
console.log(`mean held-out accuracy ${(100*accs.reduce((a,b)=>a+b)/accs.length).toFixed(2)}% (site claims 96.00% with its own protocol)`);
