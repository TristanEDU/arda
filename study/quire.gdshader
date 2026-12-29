shader_type spatial;
render_mode cull_disabled;

// Thick hand-sewn records. UV2.x selects calf, cloth, boards or the
// exposed edge of the page block. Five sheets share one draw per bay.
uniform sampler2D tooling : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D records : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D crossing : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D notes : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D journals : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D observatory : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D calf : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D nap : hint_normal,filter_linear_mipmap,repeat_enable;
#include "res://underlight.gdshaderinc"
uniform float day=.7;
varying vec3 spot;
void vertex(){ spot=VERTEX;exposed=CUSTOM0; }

void fragment(){
 vec2 surface=vec2(spot.x-spot.z*.65, spot.y+spot.z*.93+spot.x*.3);
 vec3 grain=texture(calf,surface*2.2).rgb;
 float scuff=texture(calf,surface*.762).g;
 float age=clamp(.617+2.57*grain.g+scuff*2.89,.5,1.46);
 vec3 fiber=texture(nap,surface*2.89).rgb*2.-1.;
 float material=UV2.x;
 float seed=UV2.y;
 if(material>8.5){
  // Woven silk folded about the crest. Fade the twill below pixel size,
  // retaining the broad warp and the small lozenge sewn just above the tail.
  vec2 p=UV;
  float rim=min(p.x,1.-p.x);
  vec2 df=max(fwidth(p),vec2(.002));
  float gold=1.-smoothstep(.015,.032+df.x,abs(rim-.071));
  gold+=.71*(1.-smoothstep(.008,.023+df.x,abs(rim-.145)));
  float jewel=abs(p.x-.5)+abs(p.y-.762)*.81;
  gold+=1.-smoothstep(.011,.037+df.x+df.y,abs(jewel-.226));
  gold+=1.-smoothstep(.043,.083+df.x,jewel);
  gold*=1.-smoothstep(.053,.18,max(df.x,df.y));
  float yarn=sin(p.x*142.+p.y*18.+seed)*exp(-df.x*22.);
  float weft=cos(p.y*211.+seed+1.51*yarn)*exp(-df.y*34.);
  float sheen=clamp(.72+grain.g*3.9+.11*yarn+.116*weft,.41,1.34);
  vec3 silk=COLOR.rgb*(.8+scuff*4.75)+vec3(.021,.013,.012)*exp(-rim*53.);
  ALBEDO=mix(silk,vec3(.733,.416,.122),clamp(gold,0.,1.)*.847)*sheen;
  SPECULAR=.39;
  ROUGHNESS=clamp(.687-.25*gold-.16*yarn,.37,.84);
  NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*fiber*.224);
 }else if(material>7.5){
  vec3 label=texture(notes,UV).rgb;
  ALBEDO=label*COLOR.rgb*(.948+clamp(scuff,.0,.18));
  ROUGHNESS=.866;
  SPECULAR=.174;
  NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*fiber*.108);
 }else if(material>6.5){
  // Turned leather panels. Double blind rules die away at the rubbed corners.
  vec2 edge=min(UV,1.-UV);
  vec2 xy=edge*vec2(.255,.31);
  float d=min(xy.x,xy.y);
  float aa=max(.00056,fwidth(d));
  float rule=1.-smoothstep(.00046,.00062+aa,min(abs(d-.0118),abs(d-.0165)));
  rule*=1.-smoothstep(.0016,.006,aa);
  float burnish=1.-smoothstep(.001,.012,d);
  float panel=smoothstep(.016,.022,d);
  float skin=clamp(.24+grain.r*2.8+scuff*1.3,.16,1.52);
  vec3 leather=COLOR.rgb*age*skin*(.936-.22*panel-.52*rule);
  ALBEDO=leather+vec3(.059,.033,.017)*burnish*(.12+scuff*5.);
  ROUGHNESS=.79-.194*burnish-.145*rule;
  SPECULAR=.31;
  NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*fiber*.196);
 }else if(material<1.5 || material>3.5){
  vec3 stamp;
  float gilded=0.;
  if(material>5.5){
   stamp=texture(observatory,UV).rgb;
   gilded=float(UV.x<.374 || (UV.x>.75 && UV.x<.87));
  }else if(material>4.5){
   stamp=texture(journals,UV).rgb;
   gilded=float(UV.x>.127 && UV.x<.248 && stamp.r>.23);
  }else if(material>3.5){
   stamp=texture(crossing,UV).rgb;
   gilded=float((UV.x>.128 && UV.x<.25) || (UV.x>.50 && UV.x<.627) || UV.x>.871);
  }else if(material<.5){
   stamp=texture(tooling,UV).rgb;
   gilded=1.;
  }else{
   stamp=texture(records,UV).rgb;
  }
  float metal=smoothstep(.104,.412,stamp.r+.128*stamp.g)*gilded;
  metal*=.57+min(.43,grain.g*3.+scuff*.71);
  float wear=smoothstep(.015,.197,min(UV.y,1.-UV.y));
  // Perturb the field in surface units. A worn stamp only catches
  // the specular response above a thin ridge at grazing incidence.
  vec3 ex=dFdx(VERTEX);
  vec3 ey=dFdy(VERTEX);
  vec3 dR=cross(ey,NORMAL);
  vec3 dT=cross(NORMAL,ex);
  float den=dot(ex,dR);
  float emboss=.00077*sqrt(stamp.g+.012)+.00026*metal+.00029*scuff;
  vec3 slope=(dR*dFdx(emboss)+dT*dFdy(emboss))*sign(den)/max(1e-8,abs(den));
  vec3 base=COLOR.rgb*stamp;
  float wear_line=dot(stamp,vec3(.369,.541,.09));
  // Rubbed gilt remains in the bands. The leather between them
  // darkens where the same bindings have been handled for years.
  float age_tone=.72+.21*smoothstep(.047,.321,wear_line);
  vec3 tarnish=vec3(.816,.893,.943)*age_tone;
  float polished=clamp(.3+grain.r+1.3*scuff,.25,.89);
  float dust=smoothstep(.917,.998,UV.y);
  ALBEDO=base*(.65+.51*age)*(.98+.125*wear+.14*metal)*tarnish;
  ALBEDO+=vec3(.029,.02,.011)*dust*polished;
  METALLIC=.43*metal;
  SPECULAR=.268+.235*metal;
  ROUGHNESS=clamp(.802-.27*metal-.196*polished+.09*dust,.34,.88);
  NORMAL=normalize(NORMAL-clamp(slope,vec3(-.41),vec3(.41))+mat3(VIEW_MATRIX)*fiber*.095);
 }else if(material<2.5){
  vec2 rim=min(UV,1.-UV);
  float border=1.-smoothstep(.0,.05,min(rim.x,rim.y));
  ALBEDO=COLOR.rgb*age*(1.+.82*border);
  ROUGHNESS=.694+.114*border;
  NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*fiber*.146);
 }else{
  float page=UV.y+.004*cos(UV.x*13.1+seed);
  float footprint=min(1.,fwidth(page));
  float quire=pow(.5+.5*cos(page*55.9+seed),3.)*exp(-footprint*13.);
  float leaf=sin(page*556.5+.61*cos(UV.x*8.+seed))*exp(-footprint*98.);
  float dust=.62+.388*smoothstep(.0,.14,min(UV.y,1.-UV.y));
  ALBEDO=COLOR.rgb*(.887+.102*leaf-.223*quire)*dust*(.672+.296*age);
  ROUGHNESS=.892;
  NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(.091*fiber.x,0.,quire*.199));
 }
 if(exposed.w>.086 && exposed.w<.921){
  ALBEDO*=mix(vec3(1.),relief_light(exposed,day),.68);
  AO=1.-clamp(exposed.g*.55+exposed.r*.36,.0,.84);
  AO_LIGHT_AFFECT=.094;
 }
}
