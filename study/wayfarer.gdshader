shader_type spatial;
render_mode cull_disabled;
uniform sampler2D leather:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D grain:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform bool carved=false;
void fragment(){
 vec2 uv=carved?UV:vec2(.081+.059*sin(UV.x*43.),UV.y);
 vec3 albedo=texture(leather,uv).rgb;
 float gold=carved?smoothstep(.092,.218,albedo.g)*smoothstep(.053,.154,albedo.r-albedo.b):0.;
 vec3 dirt=texture(grain,UV*vec2(2.78,1.6)).xyz*2.-1.;
 float pore=dot(albedo,vec3(.24,.43,.33))+.171*dirt.r;
 float corner=smoothstep(.3,.512,abs(UV.x-.5));
 vec3 brown=carved?vec3(1.34,1.385,1.278):vec3(.799,.75,.57);
 float shade=carved?(1.-.31*corner):(.79+.116*cos(UV.y*34.));
 float plumage=carved?smoothstep(.003,.054,albedo.b-albedo.r*.724):.0;
 vec3 chestnut=mix(albedo*brown,vec3(.037,.227,.313),plumage*.61);
 ALBEDO=mix(chestnut,vec3(.78,.543,.204),gold*.83)*shade;
 NORMAL=normalize(NORMAL-vec3(dFdx(pore),-dFdy(pore),0.)*1.243);
 METALLIC=.021+.291*gold;
 ROUGHNESS=clamp(.631+.155*dirt.g-gold*.237,.36,.934);
 AO=carved?.972:mix(.524,.953,smoothstep(.0,.27,UV.y));
}
