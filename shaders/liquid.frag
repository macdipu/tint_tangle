// Liquid layer shader: gives a flat color layer a glossy 3D cylinder look.
// Uniform order must match LiquidShader in lib/features/game/flame/render/.
#version 460 core

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;     // layer rect size in pixels
uniform vec4 uColor;    // base liquid color (premultiplied not required)
uniform float uTime;    // seconds, for surface wobble
uniform float uWobble;  // 0 = calm, 1 = sloshing after a pour

out vec4 fragColor;

void main() {
  vec2 uv = FlutterFragCoord().xy / uSize;

  // Cylindrical shading: dark at the left/right edges, bright in the middle.
  float x = uv.x * 2.0 - 1.0;
  float cylinder = sqrt(max(0.0, 1.0 - x * x));
  vec3 base = uColor.rgb * (0.55 + 0.45 * cylinder);

  // Vertical depth: slightly darker toward the bottom.
  base *= mix(1.08, 0.85, uv.y);

  // Specular streak on the left third, like studio light from top-left.
  float streak = smoothstep(0.18, 0.0, abs(uv.x - 0.25)) * 0.35;
  base += vec3(streak);

  // Wavy top surface when sloshing.
  float wave = sin(uv.x * 9.0 + uTime * 8.0) * 0.03 * uWobble;
  float alpha = uColor.a * step(wave, uv.y);

  fragColor = vec4(base * alpha, alpha);
}
