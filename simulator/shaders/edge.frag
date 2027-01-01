#version 460 core
// The soft blur where content scrolls under a bar
#include <flutter/runtime_effect.glsl>
precision highp float;

uniform vec2 u_size;
uniform vec4 u_rect;     // in pixels
uniform vec4 u_look;     // pixels per point, opacity, at the top, band in points
uniform vec4 u_color;
uniform float u_blur;
uniform sampler2D u_behind;

out vec4 color;

// A soft blur of what is behind, [u_blur] pixels wide
vec3 behind(vec2 at) {
  vec2 low = vec2(0.5) / u_size, high = 1.0 - low;
  vec3 sum = texture(u_behind, clamp(at / u_size, low, high)).rgb;
  if (u_blur < 0.2) return sum;
  float total = 1.0;
  // Points on a spiral, closer together near the middle
  for (int i = 1; i <= 24; i++) {
    float f = float(i) / 24.0;
    float a = float(i) * 2.399963;
    float d = sqrt(f) * 2.1;
    float w = exp(-0.5 * d * d);
    vec2 p = at + vec2(cos(a), sin(a)) * d * u_blur;
    sum += texture(u_behind, clamp(p / u_size, low, high)).rgb * w;
    total += w;
  }
  return sum / total;
}

void main() {
  vec2 pixel = FlutterFragCoord().xy;
  float y = (pixel.y - u_rect.y) / u_look.x;
  if (u_look.z < 0.5) y = u_rect.w / u_look.x - y;
  float band = u_look.w;
  float blurred = 1.0 - smoothstep(band * 0.3, band * 1.1, y);
  float shade = y < band * 0.5 ? mix(0.86, 0.7, y / (band * 0.5))
      : 0.7 * clamp((band * 1.1 - y) / (band * 0.6), 0.0, 1.0);
  shade *= u_color.a;
  vec3 c = behind(pixel);
  color = vec4(mix(c * blurred, u_color.rgb, shade), mix(blurred, 1.0, shade)) * u_look.y;
}
