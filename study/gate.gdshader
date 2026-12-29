shader_type spatial;
render_mode cull_disabled;
uniform sampler2D carving:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D pores:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;

float cut(vec2 p,float lod){
 vec3 burn=textureLod(carving,p,lod).rgb;
 return smoothstep(.06,.41,sqrt(dot(burn,vec3(.322,.463,.215))));
}
void vertex(){
 float grain=cut(UV,2.25);
 VERTEX.z-=.021*grain;

}
void fragment(){
 vec3 walnut=texture(carving,UV).rgb;
 vec2 d=vec2(.00167,.0011);
 vec2 x=vec2(d.x,0.);
 vec2 y=vec2(0.,d.y);
 vec2 slope=vec2(cut(UV-x,1.16)-cut(UV+x,1.16),cut(UV-y,1.16)-cut(UV+y,1.16));
 vec2 grain=texture(pores,UV*vec2(2.7,1.41)).rg-.5;
 float path=1.-smoothstep(.196,.692,length((UV-.5)-vec2(0.,.213)));
 float metal=smoothstep(.037,.169,walnut.g-walnut.b)*smoothstep(.161,.49,walnut.r);
 float bevel=smoothstep(.0001,.027,abs(UV.x-.5));
 vec3 stain=mix(vec3(.481,.417,.363),vec3(.812,.709,.554),path);
 ALBEDO=walnut*stain*(.583+.417*bevel);
 METALLIC=.66*metal;
 ROUGHNESS=clamp(.74-.104*path-.29*metal+.15*grain.y,.27,.84);
 SPECULAR=.34;
 AO=.61+.39*cut(UV,1.);
 vec3 normal=normalize(vec3(-slope.x*.55,-slope.y*.60,-1.)+vec3(grain*.32,.0));
 NORMAL=mat3(VIEW_MATRIX)*normal;
}
