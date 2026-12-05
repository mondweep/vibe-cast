//! RQ-01/02: random entangling circuits on ruqu-core.
//!   ruqu-probe sv  <n> <seed> <depth> <circuit_out> <idx_file>   -> amplitudes at indices (state vector)
//!   ruqu-probe mps <n> <seed> <depth>                           -> MPS bond dim / truncation error / time
//!   ruqu-probe limit <n>                                        -> can a state vector of n qubits be created?
use rand::{Rng, SeedableRng};
use ruqu_core::{circuit::QuantumCircuit, gate::Gate, simulator::{Simulator, SimConfig}, state::QuantumState, tensor_network::{MpsConfig, MpsState}};
use std::io::Write;
use std::time::Instant;
fn circuit(n: u32, seed: u64, depth: u32) -> QuantumCircuit {
    let mut r = rand_chacha::ChaCha8Rng::seed_from_u64(seed);
    let mut c = QuantumCircuit::new(n);
    for q in 0..n { c.h(q); }
    for d in 0..depth {
        for q in 0..n { let a: f64 = r.gen_range(0.0..std::f64::consts::TAU); match r.gen_range(0..3) { 0 => c.rx(q, a), 1 => c.ry(q, a), _ => c.rz(q, a) }; }
        let off = d % 2; let mut q = off; while q + 1 < n { c.cnot(q, q + 1); q += 2; }
    }
    c
}
fn dump(c: &QuantumCircuit, path: &str) {
    let mut f = std::fs::File::create(path).unwrap();
    for g in c.gates() { let s = match g {
        Gate::H(q) => format!("h {q}"), Gate::Rx(q, a) => format!("rx {q} {a:.17e}"), Gate::Ry(q, a) => format!("ry {q} {a:.17e}"),
        Gate::Rz(q, a) => format!("rz {q} {a:.17e}"), Gate::CNOT(a, b) => format!("cx {a} {b}"), other => format!("?? {other:?}") };
        writeln!(f, "{s}").unwrap(); }
}
fn rss() -> String { std::fs::read_to_string("/proc/self/status").unwrap().lines().filter(|l| l.starts_with("VmHWM")).collect() }
fn main() {
    let a: Vec<String> = std::env::args().collect();
    match a[1].as_str() {
        "limit" => { let n: u32 = a[2].parse().unwrap(); println!("QuantumState::new({n}) -> {:?}", QuantumState::new(n).map(|s| s.num_qubits())); }
        "sv" => {
            let (n, seed, depth): (u32, u64, u32) = (a[2].parse().unwrap(), a[3].parse().unwrap(), a[4].parse().unwrap());
            let c = circuit(n, seed, depth); dump(&c, &a[5]);
            let t = Instant::now(); let res = Simulator::run_with_config(&c, &SimConfig { seed: Some(1), ..Default::default() });
            let res = match res { Ok(r) => r, Err(e) => { println!("ERROR {e:?}"); return; } };
            let el = t.elapsed();
            let sv = res.state.state_vector(); let norm: f64 = sv.iter().map(|z| z.re * z.re + z.im * z.im).sum();
            println!("n={n} depth={depth} gates={} time={:.2}s norm={norm:.12} {}", c.gates().len(), el.as_secs_f64(), rss());
            let idx = std::fs::read_to_string(&a[6]).unwrap();
            let mut f = std::fs::File::create(format!("{}.amps", a[5])).unwrap();
            for l in idx.lines() { let i: usize = l.trim().parse().unwrap(); writeln!(f, "{i} {:.17e} {:.17e}", sv[i].re, sv[i].im).unwrap(); }
        }
        "mps" => {
            let (n, seed, depth): (u32, u64, u32) = (a[2].parse().unwrap(), a[3].parse().unwrap(), a[4].parse().unwrap());
            let c = circuit(n, seed, depth);
            let mut s = MpsState::new_with_seed(n as usize, 1, MpsConfig::default()).unwrap();
            let t = Instant::now();
            for g in c.gates() { if let Err(e) = s.apply_gate(g) { println!("ERROR {e:?}"); return; } }
            println!("MPS n={n} depth={depth} gates={} time={:.2}s max_bond_dim={} truncation_error={:.6e} {}", c.gates().len(), t.elapsed().as_secs_f64(), s.max_bond_dimension(), s.truncation_error(), rss());
        }
        _ => panic!(),
    }
}
