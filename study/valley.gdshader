shader_type sky;
uniform sampler2D landscape: source_color,filter_linear_mipmap,repeat_disable;
uniform float daylight=1.;
uniform float dusk=0.;
uniform vec3 toward_sun=vec3(.305,.221,-.926);
uniform float overcast = 0.;
// The sky remains the mountains. Its radiance pass can use the six
// directions seen from the stone for light on polished materials.
#include "res://silver.gdshaderinc"
void sky(){
 vec3 d=normalize(EYEDIR);
 if(AT_CUBEMAP_PASS && silver){
  COLOR=reflect_room(d,daylight,dusk,overcast);
 }else{
  float az=atan(d.x,-d.z);
  float el=asin(clamp(d.y,-1.,1.));
  float u=.497+az*(.313-.048*smoothstep(.42,1.66,abs(az)));
  u=1.-abs(mod(u,2.)-1.);
  float v=.428-el*.94;
  vec3 valley=texture(landscape,vec2(u,clamp(v,.002,.998))).rgb;
  vec3 sky=mix(vec3(.42,.63,.9),vec3(.119,.271,.55),smoothstep(.3,1.4,el));
  valley=mix(valley,sky,smoothstep(.29,.55,el));
  valley=mix(valley,vec3(.061,.12,.14),smoothstep(.72,.98,v));
  vec3 night=valley*vec3(.061,.119,.235);
  float sunward=pow(max(dot(d,toward_sun),0.),14.);
  vec3 warm=valley*vec3(1.27,.61,.36)+vec3(.54,.206,.062)*sunward;
  vec3 lit=mix(mix(night,valley*.964+vec3(.017,.021,.026),daylight),warm,dusk*.73);
  vec3 rain=mix(vec3(.014,.024,.045),vec3(.26,.319,.39),daylight);
  float value=dot(lit,vec3(.193,.68,.127));
  vec3 shade=mix(lit*vec3(.481,.552,.617),value*vec3(.41,.478,.54),.71)+rain*.292;
  COLOR=mix(lit,shade,overcast);
 }
}
