#version 300 es
precision highp float;
in vec2 v_texcoord;
layout(location = 0) out vec4 fragColor;
uniform sampler2D tex;

// Light is stationary in the sheet, so damaged regions agree exactly.
float ink(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * vec3(.1031, .11369, .13787));
    q += dot(q, q.yzx + 19.19);
    return fract((q.x + q.y)*q.z);
}
float pool(vec2 p) {
    vec2 a = floor(p), b = fract(p);
    b *= b*(3.0 - 2.0*b);
    return mix(mix(ink(a), ink(a + vec2(1,0)), b.x),
               mix(ink(a + vec2(0,1)), ink(a + vec2(1,1)), b.x), b.y);
}
void main() {
    vec4 body = texture(tex, v_texcoord);
    vec3 c = body.rgb;
    float low = min(min(c.r,c.g),c.b);
    float high = max(max(c.r,c.g),c.b);
    float sheet = smoothstep(.35,.978,high)*(1.-smoothstep(.034,.26,high-low));
    if(sheet>.0002) {
        vec2 p = gl_FragCoord.xy;
        vec2 uv = v_texcoord-.5;
        vec2 radius = uv + vec2(-.137,.071);
        float edge = dot(radius,radius);
        float tooth = .044*(pool(p/81.)-.51) + .021*(pool(p/vec2(8.,4.))-.5);
        tooth += .047*(ink(floor(p))-.5);
        float shade = .103*edge - tooth;
        c *= mix(vec3(1.),vec3(.945,.864,.711) - shade,sheet);
    }
    fragColor = vec4(c,body.a);
}
