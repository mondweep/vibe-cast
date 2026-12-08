# ruv-fann / ruv-fann-wsp reality check, and tiny neural nets on ESP32

Run on 8 Dec 2026 against npm, crates.io and github.com/ruvnet/ruv-FANN at commit 02431fd in a Linux cloud sandbox (Node 22, Rust 1.97). Packages: `ruv-fann@0.3.0`, `ruv-fann-wsp@0.2.1` (npm), crate `ruv-fann@0.2.3` (crates.io).

## Verdict in one paragraph

The JavaScript packages are honest and they work. The maths is correct: on random networks the WASM output matches an independent JavaScript reference to about 1e-15. Training works too: 10 out of 10 XOR runs solved it with SGD and with AdamW. The weight-editing toolkit (`ruv-fann-wsp`) does what its README says, and it refused every bad edit we tried. This is a much cleaner result than lean-agentic or QuDAG. The catches are practical ones. Installing `ruv-fann@0.3.0` pulls in 40 packages and about 10 MB of native binaries for features most people won't use. Training is capped so hard that you have to train in chunks. And the Rust crate's `no_std` feature is only a label (the README admits this), so ruv-fann itself cannot run on bare-metal ESP32. You don't need it to, though. Train with ruv-fann on the laptop, export the weights as a C header, and run them on the ESP32 with 25 lines of C. We checked that path end to end on a PC.

## Claims vs behaviour

| Claim | Result | Evidence |
|---|---|---|
| README quick start: `y=2x+1` gives `[3,5,7]` | ✅ exact, both `wasm` and `wasm-simd` backends | evidence/p1.txt |
| Training example learns `y=2x` | ✅ loss 14 → 1.2e-6, predict(4)=7.998 | p1 |
| Correct inference for Linear/ReLU/Tanh/Sigmoid | ✅ max error vs independent JS reference ≤ 8.9e-16 | p1 |
| Can learn non-linear functions | ✅ XOR (2-4-1) solved 5/5 seeds with SGD and 5/5 with AdamW | p2 |
| Inputs are validated | ✅ NaN, Infinity, wrong shapes, oversize models, use-after-dispose all rejected | p1 |
| "Weight-space programming": hash-bound patches, explicit promote, rollback | ✅ README XOR repair works (mse 0.5 → 0). Stale hash, double promote, failing proposal, wrong revision, out-of-range index, duplicate edits and topology edits are all rejected. Snapshots are defensive copies | p3 |
| Finite-difference sensitivity | ✅ −0.49999999999994 against an analytic −0.5 | p3 |
| 15 capability subpaths | ✅ all 15 import cleanly (not tested in depth) | p4 |
| SIMD backend | ⚠️ real but modest: 2.03 vs 1.51 M rows/s on a 16-32-4 MLP | p1 |
| Rust crate `no_std` feature | ⚠️ **only a label**: no `#![no_std]` anywhere, 322 `std::` uses in 58 files, and non-optional `rand` / `getrandom` deps. A build for `riscv32imc-unknown-none-elf` (ESP32-C3 bare metal) fails. To be fair, the repo README says so (line 351: "Currently a feature marker … not a supported bare-metal build"). Only the crates.io feature list makes it look supported | p8, p9 |

## Project page (ruvnet.github.io/ruv-FANN) vs reality

The page is unusually careful. It says outright that the XOR demo "does not establish useful learning, generalization or production readiness", and it reports the cases where its MLP lost (Wine: ExtraTrees 99.49% vs MLP 95.90%). Checked:

| Page claim | Result | Evidence |
|---|---|---|
| "46 tests per Node version" | ✅ repo tests run against the installed npm packages: WSP 37/37, core runtime + agenticow 9/9 = **46/46 pass** | p13-* |
| Small MLP averages 96.00% on Iris | ✅ plausible: our own independent protocol (different splits and training schedule, same 4-8-3 Tanh shape) gets **94.22%** | p12-iris.txt |
| Iris/Wine data pinned by SHA-256 | ✅ the hashes are in `scripts/wsp-benchmark-lib.mjs` and `datasets.lock.json` | repo |
| Rust crate "feedforward networks, training and model I/O" | ✅ the crate exists (0.2.3 on crates.io). Its `no_std` flag is only a label, as above | p8-p9 |

## Smaller findings

1. **Training work cap.** Each `train()` call is limited to about 1e8 operations. That means only about 80 epochs for a 123-parameter model on 300 rows. You must call `train()` in a loop. The cap is documented as a "work budget", but in practice it surprises you.
2. **The WASM is a reused binary.** The files are `ruv_swarm_wasm_bg.wasm` and `ruv_swarm_simd.wasm`, and they also export swarm, agent and forecasting classes (`WasmSwarmOrchestrator`, `OptimizedAgentSpawner`, …) that ruv-fann never uses. Harmless, but it adds dead weight (~560 KB each).
3. **Bad activation names fail without a message.** `'relu'` (lowercase) is rejected with `message === undefined`. A non-Error value is thrown from WASM.
4. **`Gelu` is supported for inference but not for training.** The README training list omits it, and nothing else mentions it.
5. **`test` scripts point to `test/`, which isn't shipped.** You can't run the package's own tests from npm.

## Supply chain

- `npm audit`: 0 vulnerabilities. Only install script: esbuild's normal `postinstall`.
- Maintainer for every package: `ruvnet` alone. All created 10–11 Nov 2026 (agenticow: Jun 2026).
- `ruv-fann`, `ruv-fann-wsp`, `ruv-fann-wasm` have **SLSA provenance** from GitHub Actions (`ruvnet/ruv-FANN`, `protected-toolkit-release.yml`, commit 56dd158). Good practice, better than most of the ruvnet stack.
- `ruv-fann@0.3.0` is an umbrella: **40 packages**, including `esbuild` and `@ruvector/rvf-node`, which ships **5 prebuilt native binaries (~10 MB)** with **no provenance**. Those load only if you import `ruv-fann/agenticow`.
- Odd dependency loop: `ruv-fann@0.3.0` → `ruv-fann-wsp@0.2.0` → `ruv-fann@0.1.2`. So two copies of the core land in `node_modules`.
- **If you only want neural nets, install `ruv-fann-wsp` (→ core 0.1.2 → wasm) or `ruv-fann@0.1.2`, not 0.3.0.**

## ESP32: is it feasible?

Yes, for small, useful networks. An ESP32 has 320–520 KB of RAM and 4–16 MB of flash. A model like the one below has 123 parameters, which is 492 bytes. Even a 10,000-parameter model is 40 KB. A forward pass of a few hundred multiply-adds takes microseconds at 160–240 MHz.

What does **not** work: running ruv-fann itself on the chip. The crate needs `std` (see above). Rust-with-std on ESP-IDF might compile it, but our attempt failed because the current nightly and `libc` don't match the ESP-IDF target (p10). That is a toolchain problem, not a ruv-fann one, and it needs Espressif's `espup` toolchain on a real machine. Either way it isn't needed:

**Train on the laptop with ruv-fann → export weights to C → run on ESP32.** Verified on a PC:

```
held-out accuracy (ruv-fann WASM, float64): 77/90
C float32 vs ruv-fann WASM float64: max abs diff 8.55e-07, same class 90/90, accuracy 77/90, params 123
```

So the 25-line C forward pass (`esp32/tiny_mlp.h`) gives the same answers as ruv-fann. The demo data is synthetic and deliberately noisy, which is why accuracy is 77/90. Real recordings will differ.

For bigger models (images, audio) use Espressif's own tools: **TensorFlow Lite Micro** (`esp-tflite-micro`, with person-detection examples) or **ESP-DL**. Both work best on the **ESP32-S3**, which has vector instructions and often 8 MB of PSRAM. **Edge Impulse** is the easiest no-code route for audio and vision.

## Three demonstrable projects

| # | Project | Board | Extra hardware (~cost) | Model | Tooling |
|---|---|---|---|---|---|
| 1 | **Gesture wand**: shake / circle / still, LED or buzzer reacts | any ESP32 | MPU6050 accelerometer (~£3), jumper wires | 6→12→3 MLP, 123 params | ruv-fann + `esp32/` in this folder (ready to flash) |
| 2 | **Machine health monitor**: learn "normal" vibration of a fan / washing machine, flag anomalies over Wi-Fi | any ESP32 | MPU6050 or ADXL345 (~£3) | small autoencoder (e.g. 16→4→16) on FFT features | ruv-fann (train) + C export |
| 3 | **Keyword spotter**: "lights on" / "lights off" toggles a relay or LED | **ESP32-S3** preferred | INMP441 I2S microphone (~£4) | 1-D CNN, ~20–50k params | Edge Impulse or TFLite Micro (ruv-fann has no conv layers) |

Stretch goal on an S3 with a camera module (ESP32-S3-EYE / XIAO ESP32S3 Sense): person detection with the `esp-tflite-micro` example.

## How to run project 1

1. Arduino IDE → install the "esp32" board package → open `esp32/esp32_gesture/esp32_gesture.ino`. Wire the MPU6050 to 3V3, GND, SDA=GPIO21 and SCL=GPIO22.
2. Flash. In Serial Monitor (115200), type `r`. Do each gesture for about a minute and copy the lines into `gestures.csv` with the label first (`0,` still, `1,` shake, `2,` circle).
3. On the laptop: `npm i ruv-fann@0.1.2`, then `node train_from_csv.mjs gestures.csv && node export_to_c.mjs model.json > esp32_gesture/model_weights.h`.
4. Re-flash and type `c`. It prints the gesture and the inference time in µs. The LED lights on "shake".

The sketch is not yet tested on hardware. The C maths has been checked against ruv-fann.

## Files

- `probes/`: every probe script (p1 core, p2 XOR/activations, p3 WSP, p4 subpaths, Rust no_std and ESP-IDF build probes)
- `evidence/`: raw outputs, npm metadata, dependency tree, audit
- `esp32/`: exporter, C runtime, host check, training scripts, Arduino sketch
