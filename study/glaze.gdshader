shader_type spatial;
uniform sampler2D clay:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
void fragment(){
 float a=6.2831853*UV.x;
 float h=UV.y+.0023*sin(a*9.)+.0013*sin(a*4.+.736);
 float mineral=texture(clay,vec2(UV.x,h*.77)).r;
 float streak=texture(clay,vec2(UV.x*2.,.051*h)).r;
 float tooth=.48*mineral+.425*streak+.095*sin(41.*h+sin(13.*a));
 vec3 celadon=mix(vec3(.016,.049,.06),vec3(.043,.261,.195),smoothstep(.14,.816,tooth));
 float drip=smoothstep(.126,.133,h+.217*(streak-.46));
 vec3 enamel=mix(vec3(.193,.079,.031)*(.62+.97*mineral),celadon,drip);
 float score=min(abs(h-.337),abs(h-.59));
 float curve=abs(h-.462-.087*sin(7.*a));
 float lower=abs(h-.463+.087*sin(7.*a));
 float ink=1.-smoothstep(.003,.011,min(score,min(curve,lower)));
 float berry=1.-smoothstep(.018,.035,length(vec2(cos(a*7.)*.24,h-.465)));
 float band=max(ink,berry)*smoothstep(.11,.538,mineral);
 ALBEDO=mix(enamel,vec3(.693,.537,.272)*(.813+tooth*.551),band);
 ROUGHNESS=.725-.47*drip+.151*band+.059*sin(274.*h);
 METALLIC=.241*band;
 SPECULAR=.391+.213*drip;
}
