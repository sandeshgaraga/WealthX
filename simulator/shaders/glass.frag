#version 460 core
// Liquid Glass. Bends, blurs and tints what is behind a rounded shape, and adds
// the light that catches its edge.
#include <flutter/runtime_effect.glsl>
precision highp float;

uniform vec2 u_size;     // what is behind, in pixels
uniform vec4 u_rect;     // the glass: left, top, width, height in pixels
uniform vec4 u_lens;     // corner radius, edge width, bend, magnification, in points
uniform vec4 u_look;     // pixels per point, opacity, dark, clear
uniform vec4 u_top;      // the material's color at the top
uniform vec4 u_bottom;   // and at the bottom
uniform vec4 u_glow;     // touch x and y in points, strength, color boost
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

// How far light bends through the edge, from the rim (0) inward (1): Snell's
// law on a squircle-shaped bevel
float bend(float t) {
  float s = 1.0 - t;
  float h = 1.0 - s * s * s * s;
  float y = pow(h, 0.25);
  float a = atan(s * s * s * pow(h, -0.75));
  float b = asin(sin(a) / 1.5);
  return min(1.0, tan(a - b) * (0.35 + y) / 0.78);
}

void main() {
  float scale = u_look.x;
  vec2 pixel = FlutterFragCoord().xy;
  vec2 half_ = u_rect.zw / scale * 0.5;
  vec2 p = (pixel - u_rect.xy) / scale - half_;
  float r = min(u_lens.x, min(half_.x, half_.y));
  vec2 q = abs(p) - (half_ - r);
  vec2 n;
  float dist;
  if (q.x > 0.0 && q.y > 0.0) {
    float l = max(length(q), 0.001);
    n = q / l;
    dist = r - l;
  } else if (q.x > q.y) {
    n = vec2(1.0, 0.0);
    dist = r - q.x;
  } else {
    n = vec2(0.0, 1.0);
    dist = r - q.y;
  }
  n *= sign(p);
  float cover = clamp(dist * scale + 0.5, 0.0, 1.0) * u_look.y;
  float t = clamp(dist / u_lens.y, 0.004, 1.0);
  vec2 shift = -n * (t < 1.0 ? bend(t) : 0.0) * u_lens.z - p * u_lens.w;
  vec3 c = behind(pixel + shift * scale);

  float dark = u_look.z, clear = u_look.w;
  c = mix(vec3(dot(c, vec3(0.213, 0.715, 0.072))), c, u_glow.w);
  if (dark + clear < 0.5) c *= 1.04;
  c = clamp(c, 0.0, 1.0);

  vec4 fill = mix(u_top, u_bottom, clamp(p.y / half_.y * 0.5 + 0.5, 0.0, 1.0));
  c = mix(c, fill.rgb, fill.a);

  float inside = max(dist, 0.0);
  float up = max(0.0, -n.y), down = max(0.0, n.y);
  if (clear > 0.5 && dark < 0.5) {
    c *= 1.0 - 0.16 * exp(-inside / 1.2) - 0.05 * down * exp(-inside / 4.0);
    c = mix(c, vec3(1.0), 0.6 * up * exp(-inside / 1.2));
  } else {
    float shine = 0.42 * up * exp(-inside / 1.6) + 0.2 * down * exp(-inside / 2.0) +
        0.12 * exp(-inside / 4.0);
    c = mix(c, vec3(1.0), shine * (dark > 0.5 ? 0.12 : 1.0));
  }

  // The rim: brightest at the top left and bottom right
  float d = (p.x / half_.x + p.y / half_.y) * 0.25 + 0.5;
  float rim = d < 0.28 ? mix(0.95, 0.35, d / 0.28)
      : d < 0.5 ? mix(0.35, 0.12, (d - 0.28) / 0.22)
      : d < 0.74 ? mix(0.12, 0.3, (d - 0.5) / 0.24)
      : mix(0.3, 0.85, clamp((d - 0.74) / 0.26, 0.0, 1.0));
  rim *= clamp((1.1 - dist) * scale + 0.5, 0.0, 1.0) * (dark > 0.5 ? 0.26 : 1.0);
  c = mix(c, vec3(1.0), rim);

  float glow = clamp(1.0 - distance(p + half_, u_glow.xy) / 90.0, 0.0, 1.0);
  c = mix(c, vec3(1.0), (dark > 0.5 ? 0.18 : 0.5) * glow * u_glow.z);
  color = vec4(c * cover, cover);
}
