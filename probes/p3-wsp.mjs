// Probe ruv-fann-wsp: README XOR repair, workbench, and lifecycle guarantees (stale hash, failed proposal, stale revision, mutation).
import * as W from 'ruv-fann-wsp';
const log = (...a) => console.log(...a);
const model = { schema:'ruv-fann.dense-layers/1', layers:[
  { inputs:2, outputs:2, weights:[1,-1,-1,1], bias:[0,0], activation:'ReLU', steepness:1 },
  { inputs:2, outputs:1, weights:[0,0], bias:[0], activation:'Linear', steepness:1 } ] };
const ds = { inputs:[0,0,0,1,1,0,1,1], targets:[0,1,1,0], rows:4 };
const pol = { maxMSE:0, maxRegressionMSE:0, maxAbsoluteError:0 };
const ws = await W.createWeightWorkspace(model); const base = ws.snapshot();
const good = { schema:'ruv-fann.weight-patch/1', baseHash: base.hash, edits:[{layer:1,parameter:'weights',index:0,value:1},{layer:1,parameter:'weights',index:1,value:1}] };
const prop = await ws.propose(good, ds, pol);
log('README XOR repair: accepted', prop.evaluation.accepted, 'baseline mse', prop.evaluation.baseline.mse, 'candidate mse', prop.evaluation.candidate.mse);
const promoted = ws.promote(prop.id, base.revision); log('promoted revision', promoted.revision);
const tryit = async (k, f) => { try { const r = await f(); log(`${k}: ACCEPTED`, r && typeof r==='object' ? JSON.stringify(r.evaluation?.accepted ?? r.revision ?? Object.keys(r)) : r); } catch(e) { log(`${k}: rejected (${e.message})`); } };
await tryit('patch with stale baseHash', () => ws.propose(good, ds, pol));
await tryit('promote same proposal twice', () => ws.promote(prop.id, promoted.revision));
const s2 = ws.snapshot();
const bad = { schema:'ruv-fann.weight-patch/1', baseHash: s2.hash, edits:[{layer:1,parameter:'weights',index:0,value:5}] };
const badProp = await ws.propose(bad, ds, pol); log('worsening patch evaluation.accepted =', badProp.evaluation.accepted, badProp.evaluation.reasons);
await tryit('promote failing proposal', () => ws.promote(badProp.id, s2.revision));
await tryit('promote with wrong expectedRevision', async () => { const p = await ws.propose({...bad, edits:[{layer:1,parameter:'bias',index:0,value:0}]}, ds, {maxMSE:1,maxRegressionMSE:1}); return ws.promote(p.id, 999); });
await tryit('out-of-range index', () => W.applyWeightPatch(s2.model, {...bad, edits:[{layer:1,parameter:'weights',index:9,value:1}]}));
await tryit('duplicate location', () => W.applyWeightPatch(s2.model, {...bad, edits:[{layer:1,parameter:'weights',index:0,value:1},{layer:1,parameter:'weights',index:0,value:2}]}));
await tryit('extra field (topology change attempt)', () => W.applyWeightPatch(s2.model, {...bad, edits:[{layer:1,parameter:'activation',index:0,value:1}]}));
// caller mutation of snapshot must not change workspace
const snap = ws.snapshot(); snap.model.layers[1].weights[0] = 42; log('snapshot defensive copy holds:', ws.snapshot().model.layers[1].weights[0] !== 42);
// Workbench
const ck = ws.snapshot().model;
const tr = await W.traceWeightModel(ck, { inputs: ds.inputs, rows:4 }); log('trace layer0 pre', tr.layers[0].preactivations, 'act', tr.layers[0].activations);
const abl = await W.createNeuronAblationPatch(ck, 0, 0); const eff = await W.evaluateWeightPatch(ck, abl, ds, {maxMSE:0, maxRegressionMSE:0});
log('ablate hidden 0: mse', eff.baseline.mse, '->', eff.candidate.mse, 'accepted', eff.accepted);
const sens = await W.analyzeWeightSensitivity(ck, ds, [{layer:1,parameter:'weights',index:0}], {epsilon:1e-4});
// analytic: out = w0*h0 + w1*h1, h0 nonzero only for (1,0)->1; mse = mean((out-y)^2); d/dw0 = 2/4*(out-y)*h0 summed = 0 at optimum
log('sensitivity', sens.method, 'derivative', sens.entries[0].derivative, '(analytic 0 at optimum)');
const sens2 = await W.analyzeWeightSensitivity(model, ds, [{layer:1,parameter:'weights',index:0}], {epsilon:1e-4});
log('sensitivity at unrepaired model', sens2.entries[0].derivative, '(analytic: 2/4*(0-1)*1 = -0.5)');
const prompt = await W.createWeightEditPrompt(ck, 'Make it compute XOR'); log('LLM prompt length', prompt.length, 'chars; contains hash', prompt.includes(ws.snapshot().hash));
// Hash canonicalisation: -0 vs 0 and missing bias
const h1 = await W.fingerprintModel(model), h2 = await W.fingerprintModel({...model, layers:[{...model.layers[0], weights:[1,-1,-1,1]}, {...model.layers[1], weights:[-0,0]}]});
log('fingerprint -0 == 0:', h1 === h2);
