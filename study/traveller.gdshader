shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D nap : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D wool : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D hide : source_color,filter_linear_mipmap,repeat_enable;
uniform float day=.5;
#include "res://underlight.gdshaderinc"
varying vec3 site;
void vertex(){
 exposed=CUSTOM0;
 site=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float cord(float x,float w,float blur){
 return 1.-smoothstep(max(0.,w-blur),w+blur,abs(x));
}

// Twin stems cross beneath a small pearl. Silk is laid into the weave
// at the turn of the stem and breaks into separate stitches near the eye.
float braid(vec2 uv,float strip,float tooth){
 float x=min(uv.x,uv.y)/strip;
 float y=max(uv.x,uv.y)/(strip*1.486);
 float blur=clamp(max(fwidth(x),fwidth(y))*.43,.009,.084);
 float detail=1.-smoothstep(.168,.671,fwidth(y));
 float filament=1.-smoothstep(.022,.147,fwidth(y));
 float angle=6.28318*y;
 float arc=(x-.5)*2.;
 float turn=.47*sin(angle);
 float edge=cord(abs(arc)-.752,.042,blur);
 float tip=cord(abs(arc)-.912,.027,blur);
 float bank=.66+.23*cos(96.*x+.13*angle)*filament;
 float knot=cord(abs(arc)-abs(turn),.061,blur);
 float ray=abs(cos(angle));
 float cut=length(vec2(arc,ray*.73));
 float bud=max(cord(cut-.257,.037,blur),cord(cut,.103,blur));
 float stitch=1.-.61*filament*pow(.5+.5*sin(angle*22.+tooth*4.),4.);
 float twig=cord(abs(arc)-(.5+.13*ray),.031,blur);
 float gold=max(edge,tip*.717);
 gold=max(gold,detail*max(max(knot*stitch,.81*bud),twig*.71));
 return clamp(gold*(bank+.21+.202*tooth),.0,1.);
}

void fragment(){
 float part=UV2.y;
 bool coat=part<1.5;
 bool cloth=part<2.5;
 bool gold=part>4.5 && part<5.5;
 bool agate=part>8.5;
 vec2 at=UV;
 vec2 marks=vec2(site.z-site.x*.42,site.y+site.x*.34);
 float speck=texture(nap,at*6.761).r;
 float linen=texture(wool,at*1.617).g;
 float patina=texture(hide,marks*1.968).r;
 float brushed=clamp(.59+speck*.665+linen*.77,.51,1.624);
 float grazing=pow(1.-abs(dot(VIEW,NORMAL)),3.38);
 vec3 fibre=vec3(.236,.109,.052);
 float alloy=.0;
 float rough=.844;
 float thread=.0;
 if(cloth){
  float border=min(at.x,at.y);
  float width=coat?.045:.037;
  float rim=1.-smoothstep(.0+width,.001+width,border);
  float design=braid(at+.0007*(speck-.4),width,speck)*rim;
  vec3 pine=coat?vec3(.036,.108,.089):vec3(.057,.126,.089);
  vec3 warp=mix(pine,vec3(.031,.047,.038),.262+.167*cos(7.*UV.x)+.118*sin(9.*UV.y));
  vec3 lining=vec3(.183,.029,.019);
  if(!FRONT_FACING)warp=lining*.85;
  fibre=mix(warp,lining*.74,rim);
  thread=design;
  float polished=smoothstep(.043,.231,.11*linen+.14*speck+patina);
  fibre=mix(fibre,vec3(.527,.334,.108)*(.847+.241*polished),thread);
  fibre*=.862+polished*.208+sin(182.*site.y+5.*speck)*.012;
  float wet=1.-smoothstep(.278,.558,site.y+.163*patina+.029*linen);
  float mud=wet*smoothstep(.11,.267,patina+.061*linen);
  fibre=mix(fibre,vec3(.086,.051,.033),mud*.758);
  rough=.931-.19*thread-.17*wet;
  alloy=.091*thread;
 }else if(gold){
  fibre=mix(vec3(.286,.097,.031),vec3(.755,.426,.17),smoothstep(.018,.231,patina));
  alloy=.783;
  rough=.36;
 }else if(agate){
  fibre=vec3(.023,.178,.137)*(.616+patina);
  rough=.145;
  alloy=.218;
 }else if(part<3.5)fibre=vec3(.113,.032,.019);
 else if(part<4.5){fibre=vec3(.147,.069,.022)*(.41+3.1*patina);rough=.55;}
 else if(part<6.5)fibre=vec3(.692,.407,.193);
 else if(part<7.5)fibre=vec3(.047,.078,.044);
 else fibre=vec3(.204,.077,.028);
 vec3 stock=fibre*UV2.x*(cloth?brushed:.761+.73*patina);
 if(agate)stock*=.724+1.112*texture(hide,marks*11.3).r;
 if(exposed.w>.086 && exposed.w<.921){
  vec3 lit=relief_light(exposed,day);
  stock*=mix(lit,sqrt(lit),.674);
  AO=1.-clamp(exposed.g*.737+exposed.r*.31,.0,.827);
  AO_LIGHT_AFFECT=.162;
 }
 float tooth=(cloth?.67*speck+.4*linen+.29*thread:.58*patina);
 NORMAL=normalize(NORMAL-vec3(dFdx(tooth),-dFdy(tooth),.0)*.784);
 ALBEDO=stock*(1.+.47*grazing);
 METALLIC=alloy;
 ROUGHNESS=rough;
 SPECULAR=cloth?.263:.422;
 RIM=cloth?.257:.037;
 RIM_TINT=.793;
}
