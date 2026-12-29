shader_type spatial;
render_mode cull_disabled;
uniform sampler2D sheets : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D creases : hint_normal,filter_linear_mipmap,repeat_enable;
#include "res://worktop.gdshaderinc"
varying vec3 p;
void vertex(){
 p=VERTEX;
}
void fragment(){
 vec3 tex=texture(sheets,UV).rgb;
 vec3 n=NORMAL;
 if(!FRONT_FACING)n=-n;
 bool pad=UV2.x>2.5;
 vec2 st=vec2(p.x+p.y*.741,p.z+p.y*.939);
 vec2 grain=texture(creases,st*(pad?1.64:4.136)).rg*2.-1.;
 float foil=pad?smoothstep(.043,.271,tex.g):0.;
 vec2 shift=vec2(.001,0.);
 float dx=texture(sheets,UV+shift).g-texture(sheets,UV-shift).g;
 float dy=texture(sheets,UV+shift.yx).g-texture(sheets,UV-shift.yx).g;
 vec2 slope=.248*grain-(pad?.39:.155)*vec2(dx,dy);
 NORMAL=normalize(n+mat3(VIEW_MATRIX)*vec3(slope.x,.18*slope.y,slope.y));
 vec2 local=work_light(p,1);
 ALBEDO=tex*COLOR.rgb*local.x;
 AO=local.y;
 AO_LIGHT_AFFECT=.36;
 ROUGHNESS=pad?.614-.276*foil:.856;
 METALLIC=foil*.628;
 SPECULAR=pad?.452:.25;
}
