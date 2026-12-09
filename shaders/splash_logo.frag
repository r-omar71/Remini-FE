// The launch animation: the Remi logo grows as one cell that divides in two,
// then three, and lands exactly on the logo shape.
//
// The finished logo comes from a distance field of the real artwork
// (assets/splash/logo_sdf.rgba.gz), so the last frame is the logo itself and
// not an approximation. Units: the logo is 1 wide, y points up, (0, 0) is its
// centre.
#version 460 core

#include <flutter/runtime_effect.glsl>

uniform vec2 uCenter; // logo centre, logical pixels
uniform float uScale; // logical pixels per logo unit
uniform float uDpr; // device pixels per logical pixel, for a 1px soft edge
uniform float uTime; // seconds since the animation started
uniform vec3 uBg;
uniform vec3 uFg;
uniform sampler2D uSdf; // 512 x 512, 16-bit distance in R (high) and G (low)

out vec4 fragColor;

const float N = 512.0;
const vec2 BP0 = vec2(0.0, 0.3298);
const vec2 BP1 = vec2(-0.3151, -0.235);
const vec2 BP2 = vec2(0.3151, -0.235);
const vec2 CEN = vec2(0.0, -0.0467);
const vec2 S0 = vec2(-0.319, 0.1427);
const vec2 S1 = vec2(0.319, 0.1427);
const vec2 S2 = vec2(0.0, -0.4211);
const float SR = 0.0917;

float dec(vec2 tc) {
  vec4 s = texture(uSdf, tc);
  return (s.r * 65280.0 + s.g * 255.0) / 65535.0 * 2.0 - 1.0;
}

// Distance to the logo body (without the three small dots). The texture is
// read texel by texel and blended here, because blending the packed bytes in
// the sampler would mix the high and low halves.
float body(vec2 p) {
  vec2 uv = vec2(p.x / 1.6 + 0.5, 0.5 - p.y / 1.6);
  vec2 cu = clamp(uv, 0.0, 1.0);
  vec2 q = cu * N - 0.5;
  vec2 i = clamp(floor(q), 0.0, N - 2.0);
  vec2 f = clamp(q - i, 0.0, 1.0);
  float a = dec((i + vec2(0.5, 0.5)) / N);
  float b = dec((i + vec2(1.5, 0.5)) / N);
  float c = dec((i + vec2(0.5, 1.5)) / N);
  float d = dec((i + vec2(1.5, 1.5)) / N);
  return mix(mix(a, b, f.x), mix(c, d, f.x), f.y) + length(uv - cu) * 1.6;
}

float seg(float x, float a, float b) { return clamp((x - a) / (b - a), 0.0, 1.0); }
// pow() is undefined for negative numbers in GLSL, so cubes are multiplied.
float cube(float x) { return x * x * x; }
float o3(float q) { return 1.0 - cube(1.0 - q); }
float io3(float q) {
  return q < 0.5 ? 4.0 * q * q * q : 1.0 - cube(-2.0 * q + 2.0) / 2.0;
}
// Ease out with a small overshoot.
float ob(float q) {
  float c = 1.70158;
  float u = q - 1.0;
  return 1.0 + (c + 1.0) * cube(u) + c * u * u;
}
float smin(float a, float b, float k) {
  float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
  return mix(b, a, h) - k * h * (1.0 - h);
}
float aa(float d) { return clamp(0.5 - d * uScale * uDpr, 0.0, 1.0); }

vec2 satp(int i) { return i == 0 ? S0 : (i == 1 ? S1 : S2); }

float hole(vec2 p, float rl) {
  float k2 = 1.64 * rl + 0.0001;
  float d = smin(length(p - vec2(0.0, 0.119)) - rl,
                 length(p - vec2(-0.1422, -0.1317)) - rl, k2);
  return smin(d, length(p - vec2(0.1422, -0.1317)) - rl, k2);
}

// Opens the hole, settles onto the exact logo, then buds the three dots off.
float finish(vec2 p, float d, float t, float t0) {
  float rl = 0.1015 * o3(seg(t, t0 - 0.3, t0 + 0.2));
  if (rl > 0.0) d = max(d, -hole(p, rl));
  float w = io3(seg(t, t0 - 0.1, t0 + 0.55));
  if (w > 0.0) d = mix(d, body(p), w);
  float s = seg(t, t0, t0 + 0.7);
  float sp = ob(s);
  float sr = SR * o3(seg(t, t0, t0 + 0.35));
  if (sr > 0.0) {
    for (int i = 0; i < 3; i++) {
      vec2 f = satp(i);
      vec2 st = vec2(f.x * 0.45, mix(CEN.y, f.y, 0.45));
      float e = length(p - mix(st, f, sp)) - sr;
      d = s >= 1.0 ? min(d, e) : smin(d, e, 0.09 * (1.0 - s) + 0.001);
    }
  }
  return d;
}

float wobble(vec2 p, vec2 c, float n, float speed, float t) {
  return 0.025 * sin(atan(p.y - c.y, p.x - c.x + 1e-5) * n + t * speed);
}

void main() {
  vec2 fc = FlutterFragCoord().xy;
  vec2 p = vec2(fc.x - uCenter.x, uCenter.y - fc.y) / uScale;
  float t = uTime;

  // One cell pops in, divides into a top and a bottom cell, then the bottom
  // one divides again into the two lower lobes.
  float pop = ob(seg(t, 0.0, 0.35));
  float q1 = seg(t, 0.4, 1.05);
  float q2 = seg(t, 1.15, 1.8);
  float kc = mix(0.03, 0.088, seg(t, 1.8, 2.2));
  float wob = 1.0 - seg(t, 1.8, 2.2);

  vec2 A = mix(CEN, BP0, ob(q1));
  vec2 B = mix(CEN, vec2(0.0, -0.235), ob(q1));
  float rA = mix(0.27, 0.1809, io3(q1)) * pop;
  float rB = mix(0.27, 0.22, io3(q1)) * pop;
  vec2 B1 = mix(B, BP1, ob(q2));
  vec2 B2 = mix(B, BP2, ob(q2));
  float rb = mix(rB, 0.1856, io3(q2));

  float dA = length(p - A) - rA * (1.0 + wobble(p, A, 5.0, 9.0, t) * wob);
  float dB1 = length(p - B1) - rb * (1.0 + wobble(p, B1, 4.0, -8.0, t) * wob);
  float dB2 = length(p - B2) - rb * (1.0 + wobble(p, B2, 4.0, 7.0, t) * wob);
  float dB = smin(dB1, dB2, max(mix(0.15, 0.03, io3(q2)), kc));
  float d = smin(dA, dB, max(mix(0.15, 0.03, io3(q1)), kc));

  // The centre fills in to join the three lobes.
  float rc = o3(seg(t, 1.8, 2.3));
  if (rc > 0.0) d = smin(d, length(p - CEN) - 0.2174 * rc, kc);

  d = finish(p, d, t, 2.25);
  fragColor = vec4(mix(uBg, uFg, aa(d)), 1.0);
}
