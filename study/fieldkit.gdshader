shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;

uniform sampler2D leather:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D stamp:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D bird:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D ink:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
#include "res://rest.gdshaderinc"
varying vec3 seat;
void vertex(){
 seat=VERTEX;
}

void fragment(){
 // Reuse inks from the writing desk, the chest and the rose in the loft.
 vec2 along=vec2(seat.x+.72*seat.y,seat.z+.51*seat.y);
 float skin=texture(leather,along*4.24).r;
 float stain=texture(leather,along*21.).r;
 float mark=UV2.y;
 float wiped=smoothstep(.05,.31,skin*.62+.63*stain);
 float polish=.18+.476*wiped;
 float dirt=.839+.512*skin+.377*stain;
 float metal=.0;
 float rough=.688;
 vec3 base=vec3(.052,.021,.013);
 if(mark<.19){
  base*=vec3(.619+2.12*skin);
  rough=.57+.137*skin;
 }else if(mark<1.54){
  vec3 dark=mix(vec3(.109,.074,.044),vec3(.202,.148,.109),wiped);
  vec3 copper=mix(vec3(.211,.082,.028),vec3(.49,.26,.093),wiped);
  vec3 brass=mix(vec3(.548,.29,.084),vec3(.844,.602,.264),wiped);
  base=mix(mix(dark,copper,smoothstep(.397,.621,mark)),brass,smoothstep(.707,.974,mark));
  metal=.394+.41*polish;
  rough=.499-.279*polish;
 }else if(mark<2.5){
  base=vec3(.136,.014,.029)*(.64+skin*2.381);
  rough=.87;
 }else if(mark<3.5){
  base=texture(ink,vec2(.012+.976*UV.x,.504+.242*UV.y)).rgb;
  base=mix(base,vec3(.843,.714,.461),.173);
  rough=.828;
 }else if(mark<4.5){
  base=texture(stamp,UV).rgb;
  rough=.421;
 }else if(mark<5.5){
  vec3 wing=texture(bird,UV*.49+.005).rgb;
  float bright=smoothstep(.021,.175,wing.g-.11*wing.r);
  base=mix(vec3(.13,.012,.022)*(.679+skin*2.188),vec3(.691,.415,.108),bright);
  rough=.848-.521*bright;
  metal=.427*bright;
 }else if(mark<6.5){
  base=vec3(.034,.233,.207);
  rough=.52;
 }else if(mark<7.5){
  base=vec3(.059,.158,.171);
  rough=.161;
  metal=.58;
 }else{
  base=texture(ink,vec2(.014+.972*UV.x,.011+.214*UV.y)).rgb;
  rough=.812;
 }
 vec2 cover=weight_at(seat.xz/vec2(1.,.55)+.5).ba;
 float shade=clamp(.711*cover.x+.264*cover.y,.0,.72);
 if(mark>2.5 && mark<3.5){
  base*=1.-shade;
 }
 ALBEDO=base*dirt*UV2.x;
 METALLIC=metal;
 ROUGHNESS=clamp(rough+.056*stain,.157,.944);
}
