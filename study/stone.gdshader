shader_type spatial;
// Polished beryl. The shell takes the reflected study from the lighting pass.
// Transmitted light also reaches the core from behind the far surface.
#include "res://silver.gdshaderinc"
uniform float dusk=0.;
uniform float overcast=0.;
uniform sampler2D sky_map: source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D inclusions : filter_linear_mipmap, repeat_enable;
uniform float daylight = 1.;
uniform float attention = 0.;
uniform float warning = 0.;
varying vec3 radial;

void vertex(){
 radial=normalize(VERTEX);
}
void fragment(){
 vec3 n=normalize(NORMAL);
 vec3 w=normalize(radial);
 vec3 incoming=normalize(mat3(INV_VIEW_MATRIX)*(-VIEW));
 vec3 path=refract(incoming,w,.659);
 float facing=clamp(dot(n,VIEW),0.,1.);
 float rim=pow(1.-facing,2.);
 // Trace the second interface of the sphere.
 float depth=-2.*dot(path,w);
 vec3 other=w+path*depth;
 vec3 outgoing=refract(path,-other,1.517);
 vec2 uv=vec2(.5+atan(outgoing.x,-outgoing.z)*.192,.438-asin(clamp(outgoing.y,-1.,1.))*.624);
 vec3 pass=textureLod(sky_map,uv,1.5).rgb;
 float milk=0.;
 float flake=0.;
 float edge=0.;
 for(int i=0;i<5;i++){
  float f=(float(i)+.5)*.2;
  vec3 p=w+path*(f*depth);
  vec2 st=vec2(p.x+p.y*.49-p.z*.32,p.y+p.z*.28)+vec2(sin(p.z*8.+TIME*.024),cos(p.x*3.+p.z*4.))*.21;
  vec3 cloudy=textureLod(inclusions,st*.101+f,1.32).rgb;
  float vein=textureLod(inclusions,st*.259-cloudy.gb*.056,.763).r;
  milk+=smoothstep(.383,.621,cloudy.g)*.102;
  flake+=smoothstep(.547,.742,vein)*.079;
  edge+=smoothstep(.471,.631,cloudy.r)*smoothstep(.493,.613,vein)*.067;
 }
 vec3 gem=vec3(.017,.081,.084);
 vec3 scatter=milk*vec3(.039,.114,.104)+flake*vec3(.245,.472,.429)+edge*vec3(.307,.464,.353);
 float caustic=pow(max(0.,dot(w,normalize(vec3(.08,-.723,.588)))),6.);
 // Thin fractures become more visible through the longer path near
 // the base. Leave the clear centre reflective.
 float belt=.148+.782*(1.-smoothstep(-.89,.014,w.y+milk*.96));
 vec3 lit=scatter*belt+caustic*(.163+milk*1.892)*vec3(.049,.286,.179);
 lit+=pow(max(0.,dot(-w,normalize(vec3(.33,.79,-.62)))),32.)*vec3(.056,.153,.169)*milk;
 // Use the second surface of the crystal to bring light in from the
 // same room as the one on the shell. The view inside is inverted.
 vec3 shell=vec3(.0);
 vec3 passage=vec3(.0);
 if(silver){
  vec3 transmit=reflect_room(normalize(outgoing),daylight,dusk,overcast);
  vec3 exterior=reflect_room(reflect(incoming,w),daylight,dusk,overcast);
  float path_clear=clamp(.91-.59*milk-.94*edge-.58*flake,.18,.87);
  vec3 absorption=exp(-depth*vec3(1.81,.901,.782));
  passage=transmit*absorption*path_clear*(.613+.252*facing);
  // Light returns to the inside of the ball after reflecting at the
  // lower interface. The high window draws a second bright arc below.
  vec3 second=reflect(path,-other);
  vec3 rim_point=normalize(other-2.*dot(second,other)*second);
  vec3 exit_ray=refract(second,-rim_point,1.517);
  vec3 echo=reflect_room(normalize(exit_ray),daylight,dusk,overcast);
  passage+=echo*absorption*absorption*(.254+.746*rim);
  float fresnel=.052+.948*pow(1.-facing,5.);
  shell=exterior*(.034+.326*fresnel);
 }
 lit+=pass*vec3(.016,.047,.041)*facing;
 lit*=1.-.37*overcast;
 ALBEDO=mix(gem*(.39+milk),vec3(.134,.042,.003),warning);
 METALLIC=.235;
 ROUGHNESS=.041+.076*milk;
 SPECULAR=.975;
 EMISSION=lit*(.26+daylight*.67)+rim*vec3(.026,.069,.067);
 EMISSION+=passage+shell;
 EMISSION=mix(EMISSION,EMISSION.bgr*vec3(1.5,.62,.28)+vec3(.13,.026,.002)*(.71+.26*cos(TIME*2.)),warning);
 EMISSION+=attention*vec3(.68,.244,.053)*pow(1.-facing,2.16)*(.79+.53*cos(TIME*2.76));
}
