shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, blend_add, fog_disabled;
#include "res://window.gdshaderinc"
uniform float beam=1.;
uniform float draft=1.;
varying vec3 fire_hue;
varying float gleam;

void vertex(){
 vec3 seed=MODEL_MATRIX[3].xyz;
 float phase=dot(seed,vec3(91.31,19.1,12.513));
 vec2 q=fract(sin(vec2(phase,phase*4.7))*6607.16);
 float t=TIME*(.374+.628*q.x)+phase;
 vec3 air=vec3(.19*cos(t*.87)+.11*sin(seed.z+t*.48),
            .17*sin(t*.89)+.24*cos(seed.y+t*.46),
            .3*sin(t*.66)+.148*cos(seed.z+t*.73));
 vec3 p=seed+air*vec3(draft,.985,draft);
 vec3 sight=p-CAMERA_POSITION_WORLD;
 float z=length(sight);
 vec3 dir=sight/max(z,.001);
 float warmth=(1.-smoothstep(.32,2.39,length(p-vec3(-3.62,1.33,-.07))));
 float shafts=.0;
 if(air_ready && beam>.01)shafts=beam*day_at(p);
 float phase_light=.411+.589*pow(max(.0,dot(toward_sun,dir)),3.);
 float gate=smoothstep(.26,.83,z)*(1.-smoothstep(3.76,7.1,z));
 float turning=.68+.21*cos(phase+t*1.83)+.11*sin(t*.56);
 gleam=(shafts*phase_light+warmth*.62)*(.61+.62*q.y)*turning*gate;
 fire_hue=mix(vec3(1.,.88,.673),vec3(1.,.514,.22),max(warmth,afterglow));
 float diameter=.0025+.00216*q.y+.00195*z;
 vec3 center=(VIEW_MATRIX*vec4(p,1.)).xyz;
 center.xy+=VERTEX.xy*diameter;
 POSITION=PROJECTION_MATRIX*vec4(center,1.);
}
void fragment(){
 vec2 xy=UV*2.-1.;
 float d=dot(xy,xy);
 ALBEDO=fire_hue;
 ALPHA=gleam*exp(-5.7*d)*.89;
}
