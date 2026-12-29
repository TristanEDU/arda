#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 windowSize;
};
layout(binding = 1) uniform sampler2D plate;
void main() {
    // Keep the keystone and its lantern together, even when the file
    // manager only occupies one narrow column beside an editor.
    float h = min(windowSize.y, windowSize.x * 1.16);
    vec2 covered = max(vec2(h * 1672. / 941., h), vec2(1.));
    vec2 uv = 1. + (qt_TexCoord0 - 1.) * windowSize / covered;
    vec3 ground = vec3(12., 25., 27.) / 255.;
    vec3 d = texture(plate, clamp(uv, vec2(0.), vec2(1.))).rgb - ground;
    // Preserve the midtones. Compress the brightest lines with one
    // factor across RGB, including a small reserve for final rounding.
    float peak = max(max(d.r, d.g), max(d.b, 0.));
    float gain = .81 * inversesqrt(1. + 62. * peak * peak);
    d *= mix(vec3(1.), vec3(1.20, 1., .77), smoothstep(.01, .22, d.r - d.b));
    float fade = smoothstep(.0, .125, uv.x) * smoothstep(.0, .19, uv.y);
    fragColor = vec4(ground + d * gain * fade, 1.) * qt_Opacity;
}
