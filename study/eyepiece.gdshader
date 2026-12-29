shader_type canvas_item;
render_mode unshaded;

uniform sampler2D plate: source_color,filter_linear_mipmap,repeat_disable;
uniform float bearing=0.;
uniform float power=1.;
uniform float daylight=1.;
uniform bool lit=false;
const float TAU2=6.28318530718;
float hair(float d,float w,float aa){
 return 1.-smoothstep(max(.0,w-aa),w+aa,abs(d));
}
void fragment(){
 vec2 dim=1./SCREEN_PIXEL_SIZE;
 float side=min(dim.x,dim.y);
 bool narrow=dim.x<dim.y*1.59;
 float fit=narrow?.887:1.;
 vec2 p=(UV-.5)*dim/(side*fit);
 float r=length(p);
 float a=atan(p.x,-p.y);
 float aa=1./(side*fit);
 // Match the irregular lip of the brass casting. Keep the glass circular
 // on every display. Feather the outer edges into leather on wide desks.
 vec2 pos=(vec2(830.,454.)+p*vec2(959.,975.))/vec2(1672.,941.);
 vec2 gap=min(pos,1.-pos);
 float fringe=min(gap.x*1.78,gap.y);
 vec3 gilt=texture(plate,pos).rgb;
 vec3 bronze=vec3(.89,.61,.238);
 vec3 gold=vec3(1.,.849,.544);
 vec3 moon=vec3(.577,.743,.861);
 vec3 black=vec3(.019,.036,.039);
 float key=.449+.464*daylight;
 float shine=.82+.17*cos(a+.68)+.03*sin(a*3.-bearing*2.);
 float edge=.398;
 float d=r-edge;
 vec3 base=gilt*(.78+.26*shine)*key;
 base=mix(black*.57,base,smoothstep(-.006,.067,fringe));
 // The inner graduated limb turns as the real optical axis moves.
 if(d<.021) {
  float m=a-bearing;
  float azimuth=abs(fract(m*180./TAU2+.5)-.5);
  float major=abs(fract(m*36./TAU2+.5)-.5);
  float dial=hair(azimuth,.032,.057)*hair(d-.014,.0021,aa);
  dial+=hair(major,.011,.013)*hair(d-.012,.004,aa);
  float pointer=hair(a,max(.0007,.020-abs(d-.019)),aa*2.)*hair(d-.007,.007,aa);
  float fill=1.-smoothstep(.017,.021,d);
  float seam=hair(d-.001,.0017,aa)+hair(d-.005,.0005,aa)+hair(d-.0175,.0008,aa);
  vec3 metal=black+bronze*(.18+.135*sin(811.*d+.21))*shine;
  metal+=gold*seam*shine*.82+moon*dial*.62;
  metal=mix(metal,gold,pointer);
  base=mix(base,metal,fill);
 }
 // Tick the true zoom on an arc just below the image.
 float aperture=abs(a);
 float band=hair(d-.008,.00108,aa)*smoothstep(2.64,2.69,aperture)*(1.-smoothstep(3.11,3.14,aperture));
 float mark=smoothstep(3.142-power*.467,3.148-power*.467,aperture);
 base=mix(base,gold,band*(.24+mark*.72));
 float mask=smoothstep(-aa,aa,d);
 float dark=.156*pow(min(1.,r/edge),4.)+.48*smoothstep(edge-.025,edge,r);
 vec3 color=mix(vec3(.008,.026,.035),base,mask);
 float alpha=mix(dark,1.,mask);
 // A fine broken reticle with no line through the work light itself.
 float radial=abs(fract((a+.785398)*4./TAU2)-.5);
 float aim=hair(radial,.002,.004)*smoothstep(.043,.061,r)*(1.-smoothstep(.084,.111,r));
 aim+=hair(r-.048,.00058,aa)*(1.-smoothstep(.09,.21,radial));
 float tick=hair(r-.389,.00057,aa);
 tick+=hair(abs(fract(a*60./TAU2+.5)-.5),.013,.023)*smoothstep(.374,.382,r)*(1.-smoothstep(.387,.389,r));
 vec3 tint=lit?gold:vec3(.106,.152,.161);
 float etch=clamp(aim*.714+tick*.437,.0,1.);
 COLOR=vec4(mix(color,tint,etch),max(alpha,etch));
}
