// Compile-only probe: does ruv-fann's std build compile for ESP-IDF (ESP32-C3, RISC-V)?
use ruv_fann::{NetworkBuilder, ActivationFunction};
pub fn tiny() -> f32 {
    let mut net = NetworkBuilder::<f32>::new().input_layer(2).hidden_layer_with_activation(4, ActivationFunction::Sigmoid, 1.0).output_layer(1).build();
    net.run(&[1.0, 0.0])[0]
}
