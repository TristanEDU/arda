#version 300 es
precision highp float;
uniform highp sampler2D detail;
uniform vec2 corner;
layout(location=0) out vec4 color;
void main(){
    // Exactly between four fully shaded subpixels, including their
    // coverage. The empty part of the tile is transparent black.
    vec2 st=(gl_FragCoord.xy-corner)*2./vec2(textureSize(detail,0));
    color=textureLod(detail,st,0.);
}
