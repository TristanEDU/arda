shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform float day = 1.;
uniform float drift = 1.;
uniform float cloud = 0.;
uniform float downpour=.0;
uniform float wind_clock=.0;
uniform bool clouds = false;
varying vec3 world;
float hash(vec2 p) {
 vec3 x = fract(p.xyx*vec3(.1781,.1121,.1572));
 x+=dot(x,x.yzx+19.73);
 return fract((x.x+x.y)*x.z);
}
float noise(vec2 p) {
 vec2 i=floor(p);
 vec2 u=fract(p);
 u=u*u*(3.-2.*u);
 return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+1.),u.x),u.y);
}
void vertex(){
 float seed=UV2.x;
 if(!clouds && UV2.y<1.5){
  float t=UV.y;
  float spray=t*t*(.033+.013*downpour);
  float curl=seed+4.31*(t-TIME);
  VERTEX.x+=spray*(sin(curl)+.73*sin(curl*1.827+UV.x*3.))+t*.016*sin(seed+TIME*2.71);
  VERTEX.z+=spray*1.88*sin(seed*.62+UV.x*4.39+(t-TIME)*2.151);
 }else if(!clouds && UV2.y<2.5){
  VERTEX.y+=.44*sin(seed+TIME*1.12);
  VERTEX.x+=.63*cos(seed*3.443+TIME*.68)*drift;
 }
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 float x=UV.x;
 float y=UV.y;
 float seed=UV2.x;
 vec3 light=mix(vec3(.073,.112,.156),vec3(.97,1.,.982),day)*(1.-.28*cloud);
 if(clouds){
  vec2 p=UV*vec2(7.,3.73)+vec2(-wind_clock*.026,MODEL_MATRIX[3].z);
  float v=.6*noise(p)+.27*noise(p*2.13+TIME*.026)+.13*noise(p*5.33);
  float envelope=smoothstep(.02,.58,y+v*.155)*smoothstep(.02,.57,1.-y)*smoothstep(-23.74,-20.24,world.y);
  ALPHA=envelope*(v*.64+.32)*clamp(drift*.63,.38,.95);
  ALBEDO=vec3(.295,.386,.447)*light;
 }else if(UV2.y>2.5){
  // Down the feeder channel to the stone lip. The last band of foam
  // travels at the speed of the falling sheet before gravity takes over.
  float t=y-TIME;
  float width=x*12.2;
  float foam=noise(vec2(width,t*4.47+seed));
  float flow=noise(vec2(width*3.41+foam,t*5.16+seed));
  float glint=noise(vec2(width*1.76+flow+y,t*13.75));
  float rim=1.-smoothstep(.019,.165,min(x,1.-x));
  float bend=smoothstep(-.48,-.091,y);
  vec3 pool=mix(vec3(.029,.081,.082),vec3(.059,.168,.187),flow);
  float fleck=smoothstep(.62,.86,foam*.41+flow*.33+glint*.26+rim*.119+bend*.153);
  ALBEDO=mix(pool+vec3(.076,.092,.109)*glint,vec3(.61,.748,.763),fleck)*light;
  ALPHA=.93;
 }else if(UV2.y>1.5){
  vec2 p=UV*3.6+vec2(seed+TIME*.091,TIME*.42+seed*.38);
  float mist=noise(p)*.58+.29*noise(2.42*p+seed)+.13*noise(6.731*p);
  float radius=distance(UV,vec2(.5));
  float lobe=1.-smoothstep(.018,.438,radius+.127*(mist-.5));
  ALPHA=(.38+.16*downpour)*lobe*smoothstep(.09,.81,mist)*smoothstep(-24.45,-23.55,world.y);
  ALBEDO=mix(vec3(.245,.353,.401),vec3(.714,.78,.812),mist)*light;
 }else{
  float jet=UV2.y;
  float t=y-TIME;
  float breakup=smoothstep(.067,1.94,y);
  float scale=mix(14.17,4.781,jet);
  float side=x*scale+seed;
  float eddy=noise(vec2(side*.412,t*2.197+seed));
  float whirl=noise(vec2(side*1.831,t*4.874+seed));
  float shift=(eddy-.5)*(.416+breakup*2.617)+(whirl-.5)*.714;
  vec2 stream=vec2(side+shift,t*(5.73+jet*1.962)+seed);
  float cascade=noise(stream);
  float shred=noise(stream*vec2(2.47,2.44)+vec2(.481,1.36)*whirl);
  float fleck=noise(stream*vec2(5.44,4.48)+cascade);
  float body=cascade*.38+shred*.38+fleck*.24;
  float vein=noise(vec2(side*1.47+.37*shift,seed+TIME*.213));
  float narrow=.5-abs(x-.5+shift*(.031+.051*jet));
  float lip=smoothstep(-.014,.244,y);
  float edge=smoothstep(.0,.139+breakup*.102,narrow);
  float density=body*.66+vein*.17+eddy*.17+.061*downpour;
  float breakage=.073*breakup+.116*jet;
  float voids=smoothstep(.236+breakage,.589+.61*breakage,density);
  float froth=smoothstep(.328,.731,body+.173*whirl-.083);
  float mass=(.278+.533*voids)*(1.-.89*breakup);
  float glaze=mix(mass,.54*voids*(1.-.53*breakup),jet);
  float gleam=pow(max(0.,1.-abs(y-.18)*2.31),3.)*.13;
  float shadow=mix(.937,.573,smoothstep(.37,2.24,y));
  vec3 dense=mix(vec3(.041,.105,.114),vec3(.341,.485,.514),froth);
  vec3 ice=mix(vec3(.171,.289,.35),vec3(.831,.902,.922),froth);
  float reflected=smoothstep(-5.831,-3.82,world.y)*(1.-smoothstep(-3.96,-1.56,world.y));
  float torch=reflected*(1.-day)*smoothstep(.30,.93,froth);
  ALBEDO=(mix(dense,ice,lip*(.143+jet*.664+.149*breakup))+vec3(gleam))*light*shadow;
  ALBEDO+=vec3(.118,.064,.028)*torch;
  ALPHA=glaze*edge*smoothstep(-24.47,-23.68,world.y);
 }
}
