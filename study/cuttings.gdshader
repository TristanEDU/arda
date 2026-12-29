shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

#include "res://underlight.gdshaderinc"
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D fibre : source_color, filter_linear_mipmap, repeat_enable;
uniform float day=1.;
varying vec3 site;

void vertex(){
 exposed=CUSTOM0;
 site=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 if(!FRONT_FACING) NORMAL=-NORMAL;
 vec2 cut=vec2(dot(site,vec3(1.,.15,.74)),dot(site,vec3(-.61,.87,.41)));
 vec3 freckle=texture(fibre,cut*7.48).rgb;
 float tone=UV2.x*(.748+2.6*freckle.r);
 vec3 base=vec3(.112,.052,.023);
 vec3 through=vec3(.0);
 float alpha=1.;
 float wet=.75;
 float spec=.27;
 float kind=UV2.y;
 if (kind>7.5){
  vec4 leaf=texture(atlas,UV);
  base=leaf.rgb*vec3(.547,.464,.346);
  float dry=1.-smoothstep(1.099,1.184,site.y);
  float steep=smoothstep(.017,.68,abs(dot(NORMAL,VIEW)));
  base*=.783+.217*steep;
  through=base*vec3(.511,.351,.272)*(.215+.891*day)*(1.-dry);
  alpha=leaf.a;
 }else if(kind>6.5){
  base=vec3(1.,.614,.154);
 }else if(kind>5.5){
  base=vec3(.757,.42,.02);
 }else if(kind>4.5){
  // Alternating translucent ridges and darker veins gather at
  // the throat. Each trumpet is made of five separate petals.
  float t=UV.x-.5;
  float vein=sin(t*46.+2.*UV.y)*sin(t*24.+UV.y);
  float pale=pow(1.-smoothstep(.0,.37,abs(t)),2.);
  base=mix(vec3(.05,.073,.294),vec3(.314,.388,.814),UV.y);
  base=mix(base,vec3(.848,.781,.624),pale*(.913-.748*UV.y));
  base*=.984+.27*vein;
  through=base*(.24+.481*day);
  wet=.608;
 }else if(kind>3.5){
  float vein=1.-smoothstep(.015,.07,abs(UV.x-.5));
  base=vec3(.064,.087,.031)*(1.+.51*vein+.16*sin(43.*UV.y-11.*abs(UV.x-.5)));
  through=base*.496;
 }else if(kind>1.5){
  base=vec3(.397,.037,.013);
  wet=.346;
  spec=.524;
 }
 ALPHA=alpha;
 ALPHA_SCISSOR_THRESHOLD=.46;
 vec3 lit=vec3(1.);
 if(exposed.w>.086 && exposed.w<.921){
  lit=mix(vec3(1.),relief_light(exposed,day),.777);
  AO=1.-clamp(exposed.g*.632+exposed.r*.414,.0,.768);
  AO_LIGHT_AFFECT=.24;
 }
 ALBEDO=base*tone*lit;
 BACKLIGHT=through*tone*lit;
 SPECULAR=spec;
 ROUGHNESS=wet;
}
