shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D stone: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D worn: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grain: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D fleck: source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D valley: source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D joints: hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D pitted: hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec3 body:source_color;
uniform vec3 dress:source_color;
uniform vec3 slates:source_color;
uniform vec3 alloys:source_color;
uniform vec3 shade:source_color;
uniform vec4 morning;
uniform vec3 evening;
uniform float sun=1.;
uniform float ray=1.;
uniform float wet=0.;
uniform float low=0.;
uniform vec3 lamp:source_color;
uniform float wick=0.;
uniform vec3 axis;
varying vec3 pos;
varying vec3 eye_normal;
varying vec2 access;
void vertex(){
 pos=VERTEX;
 eye_normal=NORMAL;
 // Seven real bearings and diffuse access, baked on this assembly.
 access=vec2(CUSTOM0.r,dot(vec4(CUSTOM0.gba,CUSTOM1.r),morning)+dot(CUSTOM1.gba,evening));
}
void fragment(){
 vec3 n=normalize(eye_normal);
 float kind=floor(UV2.y+.5);
 float ao=clamp(.207+1.017*access.x,.16,1.08);
 float direct=mix(.246,1.,access.y);
 float shine=pow(clamp(1.-dot(NORMAL,VIEW),.0,1.),3.);
 vec3 distressed=texture(fleck,UV*.97).rgb;
 vec3 dust=texture(worn,UV*.19+pos.zy*.019).rgb;
 float tool=clamp(.64+distressed.r+1.6*dust.g,.396,1.289);
 vec3 metal=alloys*tool;
 vec3 diffuse=dress;
 float gloss=.77;
 float conductive=0.;
 vec3 gleam=vec3(.0);
 float tone=UV2.x;
 vec2 plane_uv=vec2(pos.x*.631-pos.z*.713,pos.y-.241*pos.x)+vec2(.33*pos.y,.41*pos.z);
 vec2 chips=texture(pitted,plane_uv*.643).xy*2.-1.;
 float grime=clamp(.17+.638*tool-.128*length(chips),.539,1.07);
 vec2 hurt=chips*.174;
 float pits=.0;
 if(kind<1.5){
  vec2 st=UV*vec2(.32,.29);
  vec3 block=texture(stone,st).rgb;
  vec3 erosion=texture(worn,st*3.13).rgb;
  float grit=clamp(.433+2.4*erosion.r,.5,1.219);
  vec2 carved=texture(joints,st).rg*2.-1.;
  hurt=carved*(kind<.5?.496:.265)+chips*.163;
  pits=1.-.164*min(length(hurt)*2.,1.);
  if(kind<.5){
   diffuse=body*mix(vec3(.34),block*3.07,.714)*grit;
   float floorline=1.-smoothstep(-10.,-3.,pos.y-axis.y);
   diffuse*=mix(vec3(1.),vec3(.436,.521,.335),floorline);
  }else{
   diffuse=dress*mix(vec3(.677),block*2.4,.279)*(.62+grit*.418);
   diffuse=mix(diffuse,dress*(.439+.674*grit),.28);
  }
  diffuse*=grime*pits;
  gloss=.779;
 }else if(kind<2.5){
  vec3 rust=texture(fleck,UV*1.551).rgb;
  float scar=clamp(.499+3.27*dust.g+rust.g*3.1,.347,1.131);
  float patina=clamp((rust.g+.4*dust.b)*1.24,.0,.632);
  diffuse=mix(slates,vec3(.033,.154,.131),patina*.53)*scar;
  float tile=floor(pos.y*8.+.284);
  vec2 row=vec2(UV.x*4.12+.496*tile,pos.y*8.);
  float width=fwidth(row.x)*.686+.012;
  float edge=abs(fract(row.x)-.5);
  float join=smoothstep(.481-width,.481+width,edge);
  diffuse*=grime*(1.-.396*join);
  hurt=chips*.294;
  gloss=.467+.153*rust.r;
  conductive=.24;
 }else if(kind<3.5){
  diffuse=vec3(.427,.164,.057)*texture(grain,UV*vec2(.81,.47)).rgb*1.91;
  gloss=.51;
 }else if(kind<5.5){
  float bare=smoothstep(.012,.193,distressed.r+.38*dust.g);
  diffuse=mix(vec3(.056,.063,.038),metal,.618+.354*bare);
  if(kind>4.5)diffuse*=vec3(.214,.253,.268);
  hurt=chips*.251;
  conductive=.683;
  gloss=.233+.258*(1.-bare);
  float reflection=pow(.5+.5*n.y,2.)*.079+.186*shine;
  gleam=diffuse*(shine*.36+.041+reflection)*(.31+.766*sun);
 }else if(kind<6.5){
  // A blue-green, blown glass lantern. The stationary upper reflection
  // traces the same luminous horizon as the room. Only a real signal
  // generates an internal pool of colour behind the flutes.
  vec3 wind=normalize(CAMERA_POSITION_WORLD-pos);
  vec3 reflected=reflect(-wind,n);
  vec2 uv=vec2(.498+atan(reflected.x,-reflected.z)*.189,.443-asin(clamp(reflected.y,-1.,1.))*.67);
  vec3 scene=texture(valley,clamp(uv,vec2(.0),vec2(1.))).rgb;
  float caustic=pow(abs(cos(atan(n.x,n.z)*8.+.36*pos.y)),7.);
  float focus=pow(max(0.,dot(n,wind)),3.);
  float bell=1.-smoothstep(.044,.43,abs(pos.y-axis.y));
  diffuse=mix(vec3(.019,.074,.069),shade,.26)*(.409+.517*focus);
  gleam=scene*vec3(.287,.466,.529)*(.084+.69*sun)*(.34+shine*3.+.296*caustic);
  gleam+=wick*(lamp*(.112+.564*bell+.462*caustic)+vec3(.994,.75,.464)*pow(bell*focus,4.));
  // Two reflected lines from the long windows on the inside of the cup.
  float sided=abs(reflected.y-.241);
  gleam+=vec3(.317,.571,.632)*(.11+.89*sun)*
    (1.-smoothstep(.008,.048,sided+abs(sin(atan(reflected.x,reflected.z)*2.))*.12));
  hurt=chips*.026;
  gloss=.148;conductive=.44;
 }else if(kind<8.5){
  diffuse=vec3(.009,.023,.025)+dust*.088;
  gloss=.217;
  if(kind<7.5){
   gleam=vec3(.976,.482,.156)*(.511+.4*tool)*(.046+1.18*(1.-sun));
  }
 }else if(kind>=12.5){
  vec2 plane=UV*vec2(.337,.439)+.14*vec2(pos.x+pos.z,.0);
  vec3 cut=texture(stone,plane).rgb;
  vec3 timber=texture(grain,UV*vec2(.671,.334)).rgb;
  hurt=texture(joints,plane).rg*1.03-.515;
  hurt+=chips*.139;
  if(kind<13.5){
   // Pale limestone paving is worn smooth along the trail.
   diffuse=vec3(.437,.374,.263)*(.461+cut.r*1.89);
   gloss=.464;
  }else if(kind<14.5){
   diffuse=vec3(.327,.214,.112)*(.247+cut.g*3.3);
  }else if(kind<15.5){
   diffuse=vec3(.563,.43,.278)*(.654+.91*dust.g);
  }else if(kind<16.5){
   diffuse=mix(vec3(.027,.092,.097),vec3(.218,.092,.035),dust.g*3.67)*(.512+1.87*timber.g);
   float slat=fract(3.731*UV.x+floor(4.121*UV.y)*.478);
   diffuse*=.61+.381*smoothstep(.01,.063,min(slat,1.-slat));
   gloss=.391+.117*distressed.r;
   hurt=chips*.176;
   conductive=.28;
  }else if(kind<17.5){
   diffuse=vec3(.214,.066,.021)*(timber*1.56+.347);
   gloss=.576;
  }else{
   diffuse=vec3(.271,.228,.186)*(cut*2.96+.258);
  }
 }else{
  diffuse=shade*(.381+tool*.85);
  gloss=.246;
  conductive=.447;
  gleam=diffuse*shine*(.26+.63*sun);
 }
 vec3 along=normalize(cross(n,abs(n.y)>.844?vec3(1.,0.,0.):vec3(0.,1.,0.)));
 vec3 up=cross(along,n);
 vec3 rough=normalize(n+along*hurt.x+up*hurt.y);
 NORMAL=normalize(mat3(VIEW_MATRIX)*rough);
 float rain=wet*(.68+.32*n.y);
 vec3 oxidised=diffuse*(1.-rain*.258);
 float under=1.-min(1.,ao);
 float opening=clamp((n.y+.786)*.61,.0,1.);
 float illumination=mix(1.,direct,.752*ray*sun);
 float hearth=smoothstep(.0,1.,wick)*(1.-smoothstep(.36,2.28,length(pos-axis)));
 vec3 lining=vec3(.112,.139,.188)*(.023+.783*sun)*(.68+.483*opening);
 vec3 lastlight=vec3(.042,.019,.008)*low;
 if(kind!=6.){
  gleam+=diffuse*((lining+lastlight)*ao+lamp*hearth*.477);
  gleam+=diffuse*vec3(.006,.011,.023)*(.86-.71*sun)*ao;
 }
 vec3 cast=mix(vec3(1.),vec3(.583,.762,.853),under*.65);
 ALBEDO=oxidised*(tone*ao*illumination)*cast;
 ROUGHNESS=clamp(gloss*(1.-.537*rain)+under*.126,.136,.918);
 METALLIC=conductive;
 EMISSION=gleam*tone;
}
