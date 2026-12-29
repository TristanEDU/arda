shader_type spatial;
render_mode diffuse_burley;
#include "res://underlight.gdshaderinc"
uniform float day=.5;
uniform sampler2D yarn:filter_linear_mipmap,repeat_enable;
varying vec3 site;
void vertex(){
 site=VERTEX;
 exposed=CUSTOM0;
}
void fragment(){
 float twist=texture(yarn,(site.xz+site.y*vec2(.1,.71))*8.19).r;
 vec3 dyed=UV2.y<1.5?vec3(.395,.221,.088):(UV2.y<2.5?vec3(.194,.041,.017):vec3(.104,.053,.039));
 vec3 reach=exposed.w>.084 && exposed.w<.915?relief_light(exposed,day):vec3(1.);
 ALBEDO=dyed*UV2.x*(.377+1.12*twist)*reach;
 SPECULAR=.171;
 ROUGHNESS=.915;
}
