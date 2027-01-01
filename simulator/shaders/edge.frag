#version 460 core
// The soft blur where content scrolls under a bar
#include <flutter/runtime_effect.glsl>
precision highp float;

uniform vec2 u_size;
uniform vec4 u_rect;     // in pixels
uniform vec4 u_look;     // pixels per point, opacity, at the top, band in points
uniform vec4 u_color;
uniform sampler2D u_behind;

out vec4 color;

void main() {
  vec2 pixel = FlutterFragCoord().xy;
  vec2 uv = pixel / u_size;
#ifdef FLIP_Y
  uv.y = 1.0 - uv.y;
#endif
  float y = (pixel.y - u_rect.y) / u_look.x;
  if (u_look.z < 0.5) y = u_rect.w / u_look.x - y;
  float band = u_look.w;
  float blurred = 1.0 - smoothstep(band * 0.3, band * 1.1, y);
  float shade = y < band * 0.5 ? mix(0.86, 0.7, y / (band * 0.5))
      : 0.7 * clamp((band * 1.1 - y) / (band * 0.6), 0.0, 1.0);
  shade *= u_color.a;
  vec3 c = texture(u_behind, uv).rgb;
  color = vec4(mix(c * blurred, u_color.rgb, shade), mix(blurred, 1.0, shade)) * u_look.y;
}
