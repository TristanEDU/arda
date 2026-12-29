shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, blend_mix;

uniform float day=1.;
uniform float evening=0.;
uniform float overcast=0.;
uniform float rain=0.;
uniform float wind_clock=0.;
float hash(vec2 p){
 vec3 q=fract(p.xyx*vec3(.15421,.1481,.1813));
 q+=dot(q,q.yzx+43.71);
 return fract((q.x+q.y)*q.z);
}
float eddy(vec2 p){
 vec2 i=floor(p);
 vec2 f=fract(p);
 f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.)),f.x),f.y);
}

void vertex(){
 float phase=UV2.x;
 float t=UV.y-TIME;
 if(UV2.y<1.5 || UV2.y>2.5){
  float delivery=COLOR.g;
  float breakage=delivery*delivery*(.936+.834*COLOR.b);
  vec3 cross_wind=vec3(.234,0.,.671);
  VERTEX+=cross_wind*(breakage*(sin(phase+4.42*t)+.48*sin(phase+7.11*t+6.3*UV.x)));
  VERTEX.z-=breakage*rain*1.135;
 }else{
  VERTEX.y+=2.56*sin(phase+TIME*.487);
  VERTEX.z+=3.15*cos(phase+wind_clock*.528);
 }
}
void fragment(){
 float phase=UV2.x;
 float height=COLOR.g;
 float reach=COLOR.r;
 float jet=UV2.y;
 vec3 ice=mix(vec3(.061,.109,.182),vec3(.919,.956,1.),day);
 ice=mix(ice,vec3(1.,.684,.541),evening*.62);
 ice=mix(ice,ice*vec3(.354,.391,.465),overcast*.91);
 float mist=(1.-.414*overcast)*(.611+.389*reach);
 if(jet>1.5 && jet<2.5){
  vec2 p=UV*vec2(3.42,2.35)+vec2(phase+.178*wind_clock,phase*.91+TIME*.302);
  float w=.52*eddy(p)+.286*eddy(2.16*p+phase)+.194*eddy(5.96*p);
  float shape=1.-smoothstep(.015,.478,distance(vec2(.5),UV)+.214*(w-.47));
  ALBEDO=ice*vec3(.89,.966,1.)*(.389+.371*w);
  ALPHA=shape*mist*COLOR.b*smoothstep(.197,.81,w)*.489;
 }else if(jet>2.5){
  // A skin of suspended drops is caught by vortices from the jet.
  float t=UV.y-TIME;
  vec2 here=vec2(UV.x*5.6+phase,t*1.65);
  float w=.57*eddy(here)+.28*eddy(2.66*here)+.15*eddy(6.43*here);
  float d=abs(UV.x-.5)+.166*(w-.5);
  float envelope=1.-smoothstep(.076,.471,d);
  ALBEDO=ice*(.374+.616*w);
  ALPHA=envelope*smoothstep(.04,.59,height)*smoothstep(.136,.749,w)*mist*.72*(1.-smoothstep(.74,.996,height));
 }else{
  // Texture follows the water's age. The first folds accelerate as the
  // sheet separates into ribbons, then dissolve into the spray below.
  float t=UV.y-TIME;
  float x=UV.x;
  float weave=x*mix(6.883,2.663,jet)+phase;
  float thread=eddy(vec2(weave,.277*TIME+phase));
  float fold=eddy(vec2(weave*.413,t*1.591+phase));
  float span=weave+height*(fold-.5)*2.35;
  float curl=eddy(vec2(span,t*2.784));
  float shred=eddy(vec2(span*2.68+fold,t*5.447+phase));
  float froth=eddy(vec2(span*4.75+curl,t*7.872));
  float value=.337*curl+.271*shred+.176*froth+.216*fold;
  float taper=.5-abs(x-.5+(fold-.5)*height*.312);
  float edge=smoothstep(.015,.209+.053*height,taper);
  float flow=smoothstep(.271,.723,value);
  float mass=smoothstep(.17,.55,value+.16*thread-.119*jet-.118*height+rain*.072);
  float body=(.733+.208*flow)*mass*edge*mist*mix(1.,.81,jet);
  float lip=smoothstep(.0,.293,UV.y+.091*(flow-.5));
  float powder=1.-smoothstep(.76,1.,height+.016*(1.-mass));
  float glow=.293+.514*flow+.129*thread+.106*(1.-smoothstep(.14,.34,height));
  ALBEDO=ice*vec3(.874,.945,1.)*glow*(1.-.09*height);
  ALPHA=body*powder*lip;
 }
}
