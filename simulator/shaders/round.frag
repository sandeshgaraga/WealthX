#version 460 core
// A rounded rectangle, smooth at its edge
#include <flutter/runtime_effect.glsl>
precision highp float;

uniform vec2 u_size;     // in points
uniform float u_radius;
uniform float u_scale;   // pixels per point
uniform float u_margin;  // what is drawn around it, in points

out vec4 color;

void main() {
  vec2 half_ = u_size * 0.5;
  vec2 q = abs(FlutterFragCoord().xy - u_margin - half_) - (half_ - u_radius);
  float out_ = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - u_radius;
  color = vec4(clamp(0.5 - out_ * u_scale, 0.0, 1.0));
}
