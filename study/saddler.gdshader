shader_type spatial;
render_mode cull_disabled;
uniform sampler2D old_grain:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D relief:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D finish:filter_linear_mipmap,repeat_enable;
uniform sampler2D leather:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D pore:hint_normal,filter_linear_mipmap,repeat_enable;
#include "res://rest.gdshaderinc"
uniform bool coffer=false;
varying vec3 seat;
varying vec3 facing;

void vertex(){
 seat=VERTEX;
 facing=NORMAL;
}

vec4 plate(vec2 loc,vec2 tile){
 vec2 q=clamp(loc,vec2(.013),vec2(.987));
 vec3 c=texture(leather,(tile+q)*.5).rgb;
 vec2 edge=min(loc,1.-loc);
 return vec4(c,smoothstep(.01,.065,min(edge.x,edge.y)));
}

void fragment(){
 vec3 oak=texture(old_grain,UV).rgb;
 vec3 orm=texture(finish,UV).rgb;
 vec3 orig=texture(relief,UV).rgb;
 vec2 tooth=texture(pore,UV*6.67).rg-.5;
 float wear=texture(pore,UV*1.87).g;
 float raised=0.;
 float leaf=0.;
 vec3 dye=oak;
 float metal=orm.b;
 float polished=orm.g;
 if(coffer){
  // The four front panels are bounded by the old iron straps.
  float x=abs(seat.x);
  float y=seat.y;
  vec2 arch=vec2((x-.337)/.204+.5,(.213-y)/.235+.5);
  vec4 acorn=plate(arch,vec2(1.,0.));
  vec4 frieze=plate(vec2((seat.x+.46)/.92,(.096-y)*1.83+.75),vec2(0.,1.));
  float paint=acorn.a*smoothstep(.233,.244,seat.z);
  float braid=frieze.a*(1.-smoothstep(.024,.04,abs(y-.098)))*smoothstep(.236,.244,seat.z);
  float head=max(.0,acorn.g-acorn.r*.167)*paint+max(.0,frieze.g-frieze.r*.19)*braid;
  float strap=smoothstep(.05,.66,orm.b);
  leaf=smoothstep(.009,.111,head)*(.982-.64*strap);
  raised=leaf*.494;
  dye=mix(oak*vec3(.997,.769,.594),oak*vec3(1.56,1.84,1.97),strap);
  dye=mix(dye,vec3(.87,.529,.211),leaf*(.563+wear*.717));
  polished=mix(mix(.653,.396,strap),.374,leaf);
  metal=mix(orm.b*.56,.373,leaf);
  vec2 cover=weight_at(seat.xz/vec2(1.,.55)+.5).rg;
  float arc=smoothstep(.518,.561,seat.y);
  float shade=clamp(.831*cover.r+.283*cover.g,.0,.82)*arc;
  dye*=1.-shade;
  polished+=shade*.16;
  orm.r*=1.-shade;
 }else{
  float f=smoothstep(.19,.396,oak.g);
  vec2 wing=vec2((seat.z+.045)/.587+.5,(.44-seat.y)/.456+.5);
  vec4 book=plate(wing,vec2(.0));
  float side=smoothstep(.288,.336,abs(seat.x))*smoothstep(.328,.715,abs(facing.x));
  vec4 back=plate(vec2(seat.x/.63+.5,(.765-seat.y)/.406+.5),vec2(1.,0.));
  float panel=smoothstep(.124,.244,-seat.z)*smoothstep(.43,.83,abs(facing.z));
  vec3 hide=texture(leather,vec2(.541)+UV*.424).rgb;
  vec4 border=plate(vec2((seat.z+.34)/.61,(.305-seat.y)*2.111+.167),vec2(0.,1.));
  float trim=side*border.a*(1.-smoothstep(.03,.049,abs(seat.y-.305)));
  float gilding=max(.0,book.g-book.r*.146)*side*book.a+
     max(.0,back.g-back.r*.154)*panel*back.a+
     max(.0,border.g-border.r*.175)*trim;
  leaf=smoothstep(.012,.182,gilding)*f;
  raised=leaf*.226;
  float edge=abs(seat.x)*.58+smoothstep(.412,1.,seat.y)*.31;
  vec3 tan_hide=hide*vec3(.87,.992,.76)+vec3(.019,.005,.003);
  tan_hide*=mix(.804,1.136,edge)*mix(.768,1.09,wear);
  vec3 tooled=mix(tan_hide,vec3(.819,.476,.169),leaf*(.571+wear*.824));
  dye=mix(oak*vec3(.576,.402,.32),tooled,f);
  polished=mix(.485,.598-.305*leaf,f);
  metal=leaf*.366;
 }
 vec2 emboss=vec2(dFdx(raised),dFdy(raised));
 NORMAL_MAP=vec3(clamp(orig.rg+tooth*mix(.25,.08,metal)-emboss*.416,vec2(.081),vec2(.919)),orig.b);
 NORMAL_MAP_DEPTH=1.05;
 ALBEDO=dye;
 METALLIC=metal;
 ROUGHNESS=clamp(polished+(wear-.5)*.32,.221,.886);
 AO=mix(1.,orm.r,.54);
}
