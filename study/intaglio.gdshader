shader_type spatial;
render_mode cull_disabled;
uniform sampler2D inlay : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float index=0.;
uniform bool claimed=false;
uniform float glow=0.;
uniform vec3 tint:source_color=vec3(1.,.66,.38);

float luma(vec2 uv){
 vec3 c=texture(inlay,uv).rgb;
 return dot(c,vec3(.31,.58,.11));
}
void fragment(){
 vec2 p=UV-.5;
 vec2 uv=(vec2(mod(index,4.),floor(index/4.))+.5+p*.948)*.25;
 vec3 a=texture(inlay,uv).rgb;
 float h=dot(a,vec3(.31,.58,.11));
 vec2 delta=vec2(.00096,.0);
 vec2 slope=vec2(luma(uv-delta)-luma(uv+delta),luma(uv-delta.yx)-luma(uv+delta.yx));
 NORMAL_MAP=vec3(.5+slope*.54,.997);
 NORMAL_MAP_DEPTH=.93;
 float raised=smoothstep(.084,.396,h);
 vec3 bronze=vec3(.144,.081,.036);
 ALBEDO=claimed ? a*mix(.88,1.10,raised) : bronze*(.32+.76*h);
 METALLIC=claimed ? .14+.61*raised : .67;
 ROUGHNESS=claimed ? .282+.129*raised:.58;
 float rim=smoothstep(.412,.45,length(p))*(1.-smoothstep(.466,.49,length(p)));
 EMISSION=claimed?a*.133+tint*glow*(.38*rim+.095*raised):vec3(0.);
}
