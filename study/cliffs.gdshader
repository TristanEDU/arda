shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D rock:source_color,filter_linear_mipmap,repeat_enable;
varying vec3 p;
varying vec3 n;
void vertex(){
 p=VERTEX;
 n=NORMAL;
}
void fragment(){
 vec3 weights=abs(normalize(n));
 weights*=weights;
 weights*=weights;
 weights/=max(.001,weights.x+weights.y+weights.z);
 vec3 stone=texture(rock,p.xy*vec2(.092,.081)).rgb*weights.z;
 stone+=texture(rock,p.zy*.117).rgb*weights.x;
 stone+=texture(rock,p.xz*.071).rgb*weights.y;
 float wet=COLOR.b;
 float depth=COLOR.r;
 vec3 hue=mix(vec3(.886,.891,.929),vec3(.411,.476,.261),COLOR.g);
 float m=(.74+.673*COLOR.a)*mix(.42,1.14,depth);
 ALBEDO=stone*hue*m*(1.-wet*.37);
 ROUGHNESS=.95-.46*wet;
}
