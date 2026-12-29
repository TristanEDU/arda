shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
// Iron oxides and a worn brass line. A surface facing into the flue
// gets much more smoke than the exposed, often handled, outside edge.
uniform sampler2D iron_scale : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D ash : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D hammer : hint_normal,repeat_enable,filter_linear_mipmap;

#include "res://underlight.gdshaderinc"
uniform float day=.5;
varying vec3 here;

void vertex(){
 exposed=CUSTOM0;
 here=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
 vec2 grain=vec2(here.z*.741-here.x*.231,here.y*1.42+here.x*1.391+here.z*.16);
 vec2 cut=vec2(here.z*2.81+here.y*1.21,here.x*3.7+here.y*4.77);
 vec2 marks=texture(iron_scale,grain*3.2).rg;
 float bloom=texture(iron_scale,cut.yx*.259).g;
 float scale=texture(iron_scale,cut*2.77).r;
 vec3 powder=texture(ash,grain.yx*.782).rgb;
 vec2 pits=texture(hammer,cut.yx+.25).rg*2.-1.;
 vec2 ding=texture(hammer,grain*.636).rg*2.-1.;
 float smoke=max(0.,-n.y)*(.72+.28*(1.-smoothstep(.4,1.71,abs(here.z))));
 float patina=smoothstep(.09,.534,bloom*.37+marks.r*.33+marks.g*.31);
 float bronze=smoothstep(.389,.61,UV2.y);
 vec3 steel=mix(vec3(.057,.047,.039),vec3(.154,.152,.131),scale);
 vec3 metal=mix(steel,vec3(.392,.187,.053),bronze);
 metal=mix(metal,vec3(.512,.302,.115),smoothstep(.69,.94,UV2.y));
 vec3 oxidation=mix(vec3(.086,.042,.019),vec3(.036,.066,.058),bronze);
 vec3 base=mix(metal,oxidation,patina*.815)*(.51+.526*scale+.44*marks.g+.528*powder.g);
 base*=1.-smoke*(.41+.34*marks.r);
 ALBEDO=base*UV2.x;
 AO=.81;
 if(exposed.w>.086 && exposed.w<.921){
  ALBEDO*=relief_light(exposed,day);
  AO=1.-clamp(exposed.g*.66+exposed.r*.37,.0,.83);
  AO_LIGHT_AFFECT=.13;
 }
 float edge=pow(max(.0,1.-max(abs(n.x),abs(n.y))),.72);
 METALLIC=clamp(.857-patina*.296-.29*smoke+.08*edge,.13,.936);
 ROUGHNESS=clamp(.46+.27*patina-.072*bronze+.093*smoke+.071*pits.x-.212*edge,.23,.874);
 NORMAL=mat3(VIEW_MATRIX)*normalize(n+vec3(.19*ding.y+.113*pits.x,.167*ding.x+.112*pits.y,.171*ding.y+.132*pits.y));
}
