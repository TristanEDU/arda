shader_type spatial;
render_mode cull_disabled;
#include "res://worktop.gdshaderinc"
uniform sampler2D folios : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D tooth : hint_normal, filter_linear_mipmap, repeat_enable;
varying vec3 site;
void vertex(){
 site=VERTEX;
}
void fragment(){
 vec3 n=FRONT_FACING?NORMAL:-NORMAL;
 vec2 slope=texture(tooth,site.xz*6.7).rg*2.-1.;
 vec4 paper=texture(folios,UV);
 vec2 veil=work_light(site,2);
 float dark=1.-smoothstep(.073,.611,paper.g);
 NORMAL=normalize(n+mat3(VIEW_MATRIX)*vec3(slope.x,.0,slope.y)*.223);
 ALBEDO=paper.rgb*COLOR.rgb*veil.x;
 SPECULAR=.31-.192*dark;
 ROUGHNESS=.839-.067*dark;
 AO=veil.y;
 AO_LIGHT_AFFECT=.35;
}
