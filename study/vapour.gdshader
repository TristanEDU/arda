shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, fog_disabled;

// Thin jet bent away from the lip, with a widening column in the flue.
// Integrate in metres, clipped by the kettle, logs and chimney masonry.
uniform sampler2D scene : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D curl : filter_linear, repeat_enable;
uniform float urgency=0.;
varying vec3 surface;
const vec3 half_box=vec3(.217,.331,.279);
const vec3 centre=vec3(.049,.32,-.122);
void vertex(){surface=VERTEX;}

void fragment(){
 vec3 ray=normalize(mat3(INV_VIEW_MATRIX)*VERTEX);
 vec3 side=sign(ray+1.e-7);
 vec3 edge=(side*half_box-surface)/(side*max(abs(ray),vec3(.0001)));
 float end=min(edge.x,min(edge.y,edge.z));
 float raw=texture(scene,SCREEN_UV).r;
 vec4 far_point=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,max(.00001,raw),1.);
 end=min(end,length(far_point.xyz/far_point.w)-length(VERTEX));
 if(end<=.002)discard;
 float k=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.005837))));
 float step_size=end/31.;
 vec3 p=surface+centre+ray*step_size*(.28+.44*k);
 float d=0.;
 float t=TIME*.323;
 for(int i=0;i<31;i++){
  float h=max(0.,p.y);
  float turbulent=smoothstep(.021,.289,h);
  float lift=1.-exp(-h*18.);
  // Follow a narrow laminar jet round the pouring lip. Fluctuations
  // then travel up the outside of the plume with small cross eddies.
  vec2 along=vec2(.367,-.931);
  float rise=h-t;
  float drift=sin(7.91*rise+1.31*sin(2.13*t+.81*h))*.027
        +.012*sin(3.41*t+18.*rise)+.017*cos(9.*rise-t*2.31);
  vec2 axis=along*(.073*lift+.147*h)
           +vec2(-along.y,along.x)*(drift*(.096*lift+.867*turbulent));
  vec2 centreline=p.xz-axis;
  vec2 uv=vec2(p.x+.77*p.z-h*.4,.694*rise+.461*p.x+p.z*.041);
  vec2 uv2=vec2(.63*p.x-p.z*.814,h-t*.826+.068*p.z+.73*p.x);
  vec2 lateral=vec2(textureLod(curl,uv*1.458+.23,0.).r,
                    textureLod(curl,uv2*1.018-.46,0.).r)-.5;
  vec2 fine=vec2(textureLod(curl,uv2*2.721+lateral*.21,0.).r,
                 textureLod(curl,uv*3.431-lateral*.14,0.).r)-.5;
  centreline-=(lateral+.328*fine)*(.006*lift+.152*turbulent);
  float width=.0081+.145*h+.0031*urgency*lift;
  float dist=length(centreline)/width;
  float veil=.41+.88*lateral.y+fine.x;
  float falloff=smoothstep(.009,.043,h)*(1.-smoothstep(.083+.074*urgency,.308+.152*urgency,h));
  float strand=exp(-1.192*dist*dist);
  float rim=exp(-6.1*(dist-.873)*(dist-.873));
  float curled=mix(strand,strand*.79+rim*.26,turbulent);
  d+=curled*falloff*(.018/width)*mix(1.,smoothstep(.012,.832,veil),.71*lift);
  p+=ray*step_size;
 }
 float cloud=1.-exp(-d*step_size*(6.+8.4*urgency));
 ALBEDO=mix(vec3(.73,.506,.31),vec3(.91,.904,.839),.64+urgency*.26);
 ALPHA=cloud*.685;
}
