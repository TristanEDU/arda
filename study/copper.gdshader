shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tooth : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D hammered : hint_normal,filter_linear_mipmap,repeat_enable;
uniform vec3 copper : source_color=vec3(.72,.47,.24);
uniform bool tint_edges=false;
uniform float age=1.;
varying vec3 position;

void vertex() {
 position = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec2 uv=vec2(position.x*.841+position.z*.521+position.y*.19,position.y*.805-position.x*.25+position.z*.481);
 vec3 first=texture(tooth,uv*1.8).rgb;
 vec3 detail=texture(tooth,uv.yx*.581-.337).rgb;
 vec2 grain=texture(hammered,uv*1.42).rg*2.-1.;
 float ding=smoothstep(.13,.47,.54*first.g+.23*detail.g+.153*length(grain));
 float dust=clamp(.44+.73*first.g+.52*detail.r,.22,1.12);
 float patina=age*(1.-smoothstep(.033,.154,.61*first.g+.22*detail.g));
 vec3 tone=copper*(tint_edges ? COLOR.rgb : vec3(1.));
 ALBEDO=mix(tone*dust,vec3(.024,.059,.045),patina*.82);
 NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(grain*.132,grain.y*.084));
 METALLIC=clamp(.88-.33*patina-.14*ding,.32,.94);
 ROUGHNESS=clamp(.29+.11*age+.18*patina-.16*ding,.208,.67);
 SPECULAR=.62;
}
