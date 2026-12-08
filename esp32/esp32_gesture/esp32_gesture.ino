// ESP32 + MPU6050 gesture demo (Arduino IDE, "esp32" board package, any ESP32 variant).
// Mode 'r' (record): prints one CSV line of 6 features per 1-second window -> paste into gestures.csv on the laptop.
// Mode 'c' (classify, default): runs the ruv-fann-trained MLP from model_weights.h and lights the LED for "shake".
// Wiring: MPU6050 VCC->3V3, GND->GND, SDA->GPIO21, SCL->GPIO22 (classic ESP32; on S3/C3 pick any two GPIOs and change Wire.begin).
// NOT yet tested on hardware: the C maths is checked against ruv-fann on a PC (see host_check.c).
#include <Wire.h>
#include "model_weights.h"
const int MPU = 0x68, LED = 2, N = 50;          // 50 samples at 50 Hz = 1 s window
const char *NAMES[3] = {"still", "shake", "circle"};
char mode = 'c';
void setup() {
  Serial.begin(115200); pinMode(LED, OUTPUT);
  Wire.begin(21, 22); Wire.beginTransmission(MPU); Wire.write(0x6B); Wire.write(0); Wire.endTransmission(); // wake up
  Serial.println("type r to record features, c to classify");
}
void readAccel(float *g) {
  Wire.beginTransmission(MPU); Wire.write(0x3B); Wire.endTransmission(false); Wire.requestFrom(MPU, 6);
  for (int i = 0; i < 3; i++) { int16_t v = (Wire.read() << 8) | Wire.read(); g[i] = v / 16384.0f; } // +-2 g range
}
void loop() {
  if (Serial.available()) { char c = Serial.read(); if (c == 'r' || c == 'c') mode = c; }
  float sum[3] = {0}, sq[3] = {0}, g[3];
  for (int k = 0; k < N; k++) { readAccel(g); for (int i = 0; i < 3; i++) { sum[i] += g[i]; sq[i] += g[i] * g[i]; } delay(20); }
  float f[6];
  for (int i = 0; i < 3; i++) { f[i] = sum[i] / N; f[3 + i] = sqrtf(fmaxf(sq[i] / N - f[i] * f[i], 0)); }
  if (mode == 'r') { for (int i = 0; i < 6; i++) { Serial.print(f[i], 4); Serial.print(i < 5 ? ',' : '\n'); } return; }
  static float a[MODEL_MAX_WIDTH], b[MODEL_MAX_WIDTH]; float y[3];
  unsigned long t0 = micros(); tiny_mlp_run(MODEL_LAYERS, MODEL_NUM_LAYERS, f, y, a, b); unsigned long us = micros() - t0;
  int best = 0; for (int j = 1; j < 3; j++) if (y[j] > y[best]) best = j;
  digitalWrite(LED, best == 1);
  Serial.printf("%s (%.2f %.2f %.2f) in %lu us\n", NAMES[best], y[0], y[1], y[2], us);
}
