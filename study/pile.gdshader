shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D dye: source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D tufts: filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D wear: filter_linear_mipmap,repeat_enable;
#include "res://rest.gdshaderinc"
#include "res://passage.gdshaderinc"
uniform vec2 repair;
uniform vec2 burn;
varying vec2 metres;
varying vec3 rub;
void vertex(){
 metres=VERTEX.xz;
 rub=COLOR.rgb;
}
void fragment(){
 vec2 p=metres;
 float old=texture(wear,p*.175).g;
 float nick=texture(wear,p*1.13+p.yx*vec2(.06,-.045)).r;
 vec2 st=(p+vec2(old*.004,nick*.002))*3.724;
 vec2 pixel=vec2(.0029,0.);
 float nap=texture(tufts,st).g;
 vec2 tuft=vec2(nap-texture(tufts,st+pixel).g,nap-texture(tufts,st+pixel.yx).g);
 float lane=clamp(rub.r*(.789+.91*(old-.31)+.78*(nick-.29)),0.,1.);
 vec3 weave=texture(dye,UV).rgb*vec3(.953,.875,.853);
 float bright=dot(weave,vec3(.31,.59,.1));
 float dusty=clamp(.4*lane+.19*(.49-nick),.0,.58);
 vec3 tone=mix(weave,vec3(.023,.016,.007)+vec3(1.63,1.26,.946)*bright*1.13,dusty);
 tone+=vec3(.045,.028,.014)*smoothstep(.59,.82,lane+nap*.19)*(.27+nick*.98);
 float belt=rub.b;
 tone=mix(tone,vec3(.079,.028,.021)*(.61+.69*nick+nap),belt*.41);
 // Narrow strip of older, coarser wool, darned along the direction of a tear.
 vec2 cut=p-repair;
 cut.y+=cut.x*.291;
 float hole=length(vec2(cut.x*5.9,cut.y*19.3))-.81-.54*nick;
 float rent=1.-smoothstep(-.06,.039,hole);
 float stitch=.5+.5*sin(p.x*659.+5.5*old+4.2*nick);
 tone=mix(tone,vec3(.094,.037,.023)*(.616+.273*stitch+.36*nick),rent*.94);
 float fire=length((p-burn)*vec2(9.,13.))-.18-.706*nick;
 tone=mix(tone,vec3(.038,.015,.008),.68*(1.-smoothstep(-.05,.21,fire)));
 vec4 touch=weight_at(p/11.+.5);
 float weight=clamp(.717*touch.r+.422*touch.g,.0,.831);
 tone*=1.-.78*weight;
 tone*=1.-vec3(.091,.107,.163)*touch.b;
 vec4 traces=residue(p);
 tone*=1.-vec3(.39,.44,.53)*traces.r;
 tone=mix(tone,vec3(.229,.203,.159)*nap,.43*traces.b);
 float pressed=1.-lane*.41-weight*.48-.25*traces.r;
 ALBEDO=tone*(1.+(nap-.62)*1.23*pressed)*rub.g;
 NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(tuft.x,.0,tuft.y)*pressed*.953);
 SPECULAR=.163;
 ROUGHNESS=.968-.113*lane;
 AO=clamp(.73+.39*nap,.67,1.)*(1.-.552*weight);
}
