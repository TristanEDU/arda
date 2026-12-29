shader_type spatial;
render_mode unshaded,blend_add,cull_back,depth_draw_never,fog_disabled;
uniform sampler3D heat : filter_linear,repeat_disable;
uniform sampler2D scene : hint_depth_texture,filter_nearest,repeat_disable;
uniform sampler2D curl : filter_linear,repeat_enable;
uniform float density=.72;
uniform float time_frames=0.;
uniform int samples=25;
varying vec3 source;
const vec3 span=vec3(.656,1.40,2.24);

void vertex(){
 source=VERTEX;
}

vec3 offset(float i) {
 return vec3(mod(i,5.),mod(floor(i*.2),5.),floor(i*.04))*.2;
}

void fragment(){
 vec3 direction=normalize(mat3(INV_VIEW_MATRIX)*VERTEX);
 vec3 sign_d=sign(direction+vec3(.0000001));
 vec3 far_plane=(sign_d*.5*span-source)/(sign_d*max(abs(direction),vec3(.00001)));
 float distance_box=min(far_plane.x,min(far_plane.y,far_plane.z));
 float raw=texture(scene,SCREEN_UV).r;
 vec4 bound=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,max(.00001,raw),1.);
 float limit=min(distance_box,length(bound.xyz/bound.w)-length(VERTEX));
 if(limit<=.001)discard;
 vec3 start=(source/span).zyx+.5;
 vec3 step_dir=(direction/span).zyx;
 vec3 current=offset(floor(time_frames));
 vec3 next=offset(mod(floor(time_frames)+1.,125.));
 float phase=fract(time_frames);
 float k=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.005837))));
 // Beyond these planes the fuel has spent itself. Clip to the
 // lit height before the expensive three-dimensional samples.
 float lo=0.;
 if(abs(step_dir.y)>.00001){
  vec2 edge=(vec2(.01,.853)-start.y)/step_dir.y;
  lo=max(lo,min(edge.x,edge.y));
  limit=min(limit,max(edge.x,edge.y));
 }
 limit-=lo;
 if(limit<=.001)discard;
 start+=lo*step_dir;
 float rate=samples>40?84.:mix(32.,43.,1.-smoothstep(1.24,4.34,length(VERTEX)));
 int count=min(samples,max(5,int(ceil(limit*rate))));
 float stride=limit/float(count);
 vec3 ray=start+step_dir*(.447+.106*k)*stride;
 vec3 hop=step_dir*stride;
 vec3 radiance=vec3(0.);
 float clear=1.;
 float close_up=1.-smoothstep(1.8,4.6,length(VERTEX));
 for(int i=0;i<64;++i){
  if(i>=count || clear<.035)break;
  vec3 p=ray;
  // The drifting fine eddies rise with the hot products. Use a
  // separate, slower cross-draft at the grate, continuous through the seam.
  vec2 eddy=vec2(p.x*2.45+p.z*.381,p.y*.685-TIME*.76);
  vec2 shift=vec2(textureLod(curl,eddy,0.).r,textureLod(curl,eddy*.619+vec2(.37,-.07),0.).r)-.5;
  float high=smoothstep(.22,.71,p.y);
  float flutter=(.42+.58*close_up)*(.61+.82*high);
  p.xy+=shift*vec2(.049,.037)*flutter;
  p.z+=shift.x*.107*flutter;
  float filament=textureLod(curl,vec2(p.x*5.7-p.z*.624,p.y*1.134-TIME*1.467)+shift*.103,0.).r;
  p.x+=(filament-.5)*.019*flutter;
  vec3 cell=clamp(p,vec3(.005,.007,.014),vec3(.995,.993,.986))*.2;
  float t=mix(textureLod(heat,current+cell,0.).r,textureLod(heat,next+cell,0.).r,phase);
  // Reserve the brightest light for the small hot zone. Spent fuel
  // above it becomes transparent instead of wrapping the flame in orange.
  t+=t*(.687+high*.402)*(filament-.50);
  float foot=smoothstep(.193,.338,p.y);
  float fresh=1.-smoothstep(.344,.704,p.y+shift.x*.236+.058*abs(p.x-.5));
  float heat_level=max(.0,t-.023)*(.842+.158*fresh);
  float body=smoothstep(.168,.483,heat_level);
  float front=body*(1.-smoothstep(.407,.689,heat_level));
  float bright=smoothstep(.308,.688,heat_level);
  float weight=density*stride*(6.31*front+7.97*bright)*fresh;
  float blue=smoothstep(.097,.293,heat_level)*(1.-smoothstep(.29,.435,heat_level))*(1.-foot);
  vec3 soot=mix(vec3(.96,.079,.003),vec3(3.39,.985,.052),bright);
  soot+=vec3(2.169,2.32,.961)*smoothstep(.587,.883,heat_level);
  float veil=clamp(weight*.34,.0,.88);
  radiance+=clear*(soot*weight+vec3(.028,.056,.132)*blue*stride*4.6);
  clear*=1.-veil;
  ray+=hop;
 }
 ALBEDO=radiance/(1.+.087*radiance.r);
 ALPHA=1.;
}
