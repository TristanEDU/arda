shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx,cull_disabled;
uniform sampler2D hide:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grain:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D scars:filter_linear_mipmap,repeat_enable;
uniform sampler2D dust:source_color,filter_linear_mipmap,repeat_enable;
uniform float day=.5;
#include "res://underlight.gdshaderinc"

varying vec3 point;
void vertex(){
 point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 exposed=CUSTOM0;
}
void fragment(){
 vec3 p=point;
 vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
 vec2 a=vec2(p.x+p.z*.44,p.y+.64*p.z)*3.3;
 vec2 b=vec2(p.x-p.z*.781,p.y-.31*p.x)*5.31;
 vec3 leather=texture(hide,a).rgb;
 vec2 tooth=texture(grain,a*1.82).rg*2.-1.;
 vec2 scuff=texture(scars,b.yx*.746).rg;
 vec2 holes=texture(scars,a*5.).rg;
 vec2 flick=texture(scars,b.yx*7.93).rg;
 float silt=texture(dust,b*1.16).g;
 float rubbing=smoothstep(.027,.317,leather.r*.75+scuff.g*.41+.41*holes.r);
 float polish=.124+.633*rubbing;
 float unsealed=.11+scuff.r*.821+holes.g*.483;
 float age=.492+.46*leather.r+.432*scuff.g+.716*flick.r+.224*holes.r;
 float rain=1.-smoothstep(.01,.055+scuff.r*.063,p.y);
 float dirt=smoothstep(.19,.46,scuff.r+.518*holes.g+flick.g*.27);
 dirt*=1.-smoothstep(.017,.096,p.y-.067*scuff.g-.038*flick.r);
 vec3 colour=mix(vec3(.063,.019,.009),vec3(.184,.068,.024),polish);
 float kind=UV2.y;
 float rough=.567;
 float metal=.0;
 if(kind<1.5){
  colour=vec3(.042,.021,.014);
  rough=.719;
 }else if(kind<2.5){
  colour*=vec3(1.,.83,.752);
 }else if(kind<3.5){
  colour=vec3(.087,.032,.011);
 }else if(kind<4.5){
  colour=vec3(.018,.012,.009);
  rough=.83;
 }else if(kind<5.5){
  colour=vec3(.162,.073,.038);
  rough=.531;
 }else if(kind<6.5){
  colour=mix(vec3(.013,.057,.058),vec3(.087,.152,.121),rubbing);
  rough=.772;
 }else if(kind<7.5){
  colour=vec3(.553,.343,.143);
  rough=.725;
 }else if(kind<8.5){
  colour=mix(vec3(.23,.082,.022),vec3(.633,.409,.147),polish);
  metal=.76;
  rough=.393;
 }else if(kind<9.5){
  colour=vec3(.216,.127,.058);
  rough=.733;
 }else if(kind<10.5){
  dirt=1.;
  colour=vec3(.086,.039,.017);
 }else{
  colour=mix(vec3(.022,.011,.008),vec3(.097,.042,.019),unsealed);
  rough=.481;
 }
 // Dry flecks above the oiled vamp, saturated peat under the sole.
 vec3 peat=mix(vec3(.096,.058,.034),vec3(.058,.029,.015),rain);
 colour=mix(colour,peat*(.59+1.9*silt+flick.r*.37),dirt);
 float nap=kind<6.5 || kind>10.5?.86:.99;
 float black=kind>3.51 && kind<4.5?.4:.72;
 ALBEDO=colour*age*UV2.x*nap;
 SPECULAR=metal>.5?.47:.319;
 if(metal<.5)ALBEDO*=black;
 METALLIC=metal;
 ROUGHNESS=clamp(rough-.13*rain+.19*unsealed+.19*dirt-.11*polish,.279,.956);
 if(exposed.w>.086 && exposed.w<.921){
  ALBEDO*=relief_light(exposed,day);
  AO=1.-clamp(exposed.g*.66+exposed.r*.37,.0,.88);
  AO_LIGHT_AFFECT=.17;
 }
 vec2 change=tooth*(.31+.13*dirt);
 NORMAL=mat3(VIEW_MATRIX)*normalize(n+vec3(change.x,change.y,change.x*.661-change.y*.64));
}
