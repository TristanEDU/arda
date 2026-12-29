shader_type spatial;
// Forged iron, a smoke-blackened copper belly, patinated solder and
// a fine double wave scored between the two wires on the shoulder.
uniform sampler2D mottled : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D hammered : hint_normal,repeat_enable,filter_linear_mipmap;
uniform sampler2D scorch : repeat_enable,filter_linear_mipmap;
varying vec3 p;

void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-vec3(-4.095,.913,.493);
}

void fragment(){
 vec2 u=vec2(p.x*1.729+p.z*2.617+p.y*.213,p.y*2.93+p.z*.153-p.x*.86);
 vec2 crosscut=vec2(p.x*3.29-p.z*1.37+p.y*.613,p.y*2.147-p.z*.382+p.x*.86);
 vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
 float scuff=texture(mottled,u).g;
 float weather=texture(mottled,u*.31+.443).r;
 float spot=texture(scorch,crosscut*1.379).g;
 float bloom=texture(scorch,u.yx*.348+.272).r;
 vec2 dents=texture(hammered,crosscut.yx*.584+.216).rg*2.-1.;
 vec2 pits=texture(hammered,u*2.17).gr*2.-1.;
 float patina=1.-smoothstep(.019,.187,.354*weather+.229*scuff+.153*spot);
 float roughness=.312+.23*patina+.059*bloom+.047*pits.x;
 float metal=.88-.32*patina;
 float age=clamp(.214+.98*scuff+1.14*spot+.712*bloom,.29,1.309);
 float kind=UV2.y;
 vec3 base=vec3(.214,.071,.024);
 float smoke=(1.-smoothstep(.048,.144,p.y+.064*(spot-.211)+.039*(bloom-.354)));
 if(kind<.52) {
  base=vec3(.078,.06,.045);
  roughness+=.098;
 }else if(kind<1.32 || (kind>2.5 && kind<3.5)){
  if(kind>.85) {
   base=vec3(.481,.284,.129);
   roughness-=.044;
  }
  if(kind>2.5){
   // Waves meet at each of the twelve rivets. Hint at the worn edges
   // only where the two cuts are still larger than the pixel footprint.
   float a=UV.x*37.69911184;
   float h=(UV.y-.103)*151.;
   float phase=sin(a);
   float d=abs(abs(phase)-abs(h));
   float aa=clamp(fwidth(h)+fwidth(phase)*.54,.062,2.);
   float rivet=length(vec2(phase*1.58,h));
   float engrave=1.-smoothstep(.036,.164+.43*aa,d);
   float bright=1.-smoothstep(.151,.249+.3*aa,rivet);
   float thread=1.-smoothstep(.073,.16+.3*aa,abs(abs(h)-1.34));
   float gold=mix(.74,1.42,clamp(thread+bright,0.,1.))-.63*engrave;
   base*=mix(gold,.61,smoothstep(.52,1.28,aa));
   roughness+=(.084*engrave-.058*bright);
   n.y+=.21*(bright+thread-engrave)*sign(h)*clamp(1.-aa,0.,1.);
   smoke*=.51;
  }
 }else if(kind<2.5){
  base=vec3(.012,.006,.004);
  metal=.08;
  roughness=.923;
 }else{
  base=vec3(.124,.042,.021);
  roughness=.49;
  metal=.02;
 }
 vec3 oxide=mix(vec3(.041,.047,.031),vec3(.043,.102,.075),smoothstep(.41,.69,patina));
 base=mix(base*age,oxide*age,patina*.76);
 base=mix(base,vec3(.013,.008,.006)*(.22+1.9*spot+.74*bloom),smoke*.968);
 n+=vec3(dents*.38,dents.y*.18)+vec3(pits.y*.176,pits.x*.17,pits.x*.21);
 NORMAL=mat3(VIEW_MATRIX)*normalize(n);
 ALBEDO=base*clamp(UV2.x,.2,1.16);
 ROUGHNESS=clamp(roughness+.36*smoke,.224,.92);
 METALLIC=clamp(metal-.53*smoke,.03,.928);
 SPECULAR=.59;
}
