shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;

uniform sampler2D relief : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float day=.5;
#include "res://underlight.gdshaderinc"
void vertex(){
 exposed=CUSTOM0;
}
void fragment(){
 vec3 oak=texture(relief,UV).rgb;
 float value=dot(oak,vec3(.35,.51,.14));
 float rubbed=smoothstep(.052,.33,value);
 vec3 wood=mix(oak*vec3(.872,.796,.702),oak*vec3(1.109,.924,.744),rubbed);
 ALBEDO=wood*UV2.x;
 ROUGHNESS=.791-rubbed*.361;
 METALLIC=.019+.063*rubbed;
 if(exposed.w>.086 && exposed.w<.921){
  ALBEDO*=relief_light(exposed,day);
  AO=1.-clamp(exposed.g*.62+exposed.r*.36,.0,.745);
  AO_LIGHT_AFFECT=.14;
 }
 // Fine marks run across the rounded shoulders of each carved leaf.
 float depth=.0025*sqrt(value+.003);
 vec3 dx=dFdx(VERTEX);
 vec3 dy=dFdy(VERTEX);
 vec3 au=cross(dy,NORMAL);
 vec3 av=cross(NORMAL,dx);
 float area=dot(dx,au);
 vec3 slope=sign(area)*(dFdx(depth)*au+dFdy(depth)*av)/max(abs(area),1.e-9);
 NORMAL=normalize(NORMAL-slope/(1.+1.154*length(slope)));
}
