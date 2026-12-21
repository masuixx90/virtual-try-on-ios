#version 460 core
#include <flutter/runtime_effect.glsl>

// ImageFilter.shader 自动注入 uSize 与 uTexture（顺序不可颠倒）
uniform vec2 uSize;
uniform sampler2D uTexture;

out vec4 fragColor;

void main() {
    vec2 uv = FlutterFragCoord().xy / uSize;

    // 左半幅 [0.0, 0.5] 采样彩色 RGB，右半幅 [0.5, 1.0] 采样灰度 Alpha
    vec2 rgbUv = vec2(uv.x * 0.5, uv.y);
    vec2 alphaUv = vec2(0.5 + uv.x * 0.5, uv.y);

    vec3 rgb = texture(uTexture, rgbUv).rgb;
    float a = smoothstep(0.04, 0.96, texture(uTexture, alphaUv).r);

    // Impeller ImageFilter.shader 输出 Premultiplied Alpha
    fragColor = vec4(rgb * a, a);
}
