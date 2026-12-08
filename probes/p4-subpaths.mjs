for (const s of ['wsp','search','lifecycle','invariants','agenticow','registry','huggingface','cloudflare','cloudflare/build','swarm','loop','ruos','contracts','constellation','telemetry']) {
  try { const m = await import('ruv-fann/'+s); console.log(s.padEnd(18), 'OK', Object.keys(m).length, 'exports'); } catch(e) { console.log(s.padEnd(18), 'FAIL', e.message.split('\n')[0]); }
}
