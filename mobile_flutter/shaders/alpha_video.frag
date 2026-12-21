#version 460 core
#include <flutter/runtime_effect.glsl>

// ImageFilter.shader 自动注入 uSize 与 uTexture（顺序不可颠倒）
uniform vec2 uSize;
uniform sampler2D uTexture;

out vec4 fragColor;

void main() {
    // 输入层为左右拼接的 2W × H（左半 RGB | 右半 Alpha），
    // 输出层同为 2W × H：把完整人像映射到左半幅 [0, 0.5]，
    // Flutter 侧只需裁切左半幅即为正确比例的透明人像。
    vec2 uv = FlutterFragCoord().xy / uSize;

    vec2 rgbUv = vec2(uv.x * 2.0, uv.y);
    vec2 alphaUv = vec2(0.5 + uv.x, uv.y);

    vec3 rgb = texture(uTexture, rgbUv).rgb;
    float a = texture(uTexture, alphaUv).r;

    // 柔和阈值，消除 4:2:0 压缩带来的极微弱噪点
    a = smoothstep(0.04, 0.96, a);

    // Impeller ImageFilter 输出需为 Premultiplied Alpha
    fragColor = vec4(rgb * a, a);
}
