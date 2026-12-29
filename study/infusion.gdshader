shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, fog_disabled;

// Slow convection from a broad surface. The cup is on the other side
// of the fire so this is a loose veil, without the jet from the spout.
uniform sampler2D scene:hint_depth_texture,filter_nearest,repeat_disable;
uniform sampler2D curl:filter_linear,repeat_enable;
uniform float urgency=.0;
varying vec3 wall;
const vec3 extent=vec3(.103,.151,.103);
void vertex(){wall=VERTEX;}

void fragment(){
 vec3 ray=normalize(mat3(INV_VIEW_MATRIX)*VERTEX);
 vec3 side=sign(ray+1.e-7);
 vec3 far_edge=(side*extent-wall)/(side*max(abs(ray),vec3(.0001)));
 float reach=min(far_edge.x,min(far_edge.y,far_edge.z));
 vec4 depth=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,max(.00001,texture(scene,SCREEN_UV).r),1.);
 reach=min(reach,length(depth.xyz/depth.w)-length(VERTEX));
 if(reach<=.001)discard;
 float bias=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.005837))));
 float stride=reach/22.;
 vec3 point=wall+vec3(.0,.15,.0)+ray*stride*(.27+.46*bias);
 float seconds=TIME*.158;
 float fog=.0;
 for(int i=0;i<22;i++){
  float h=point.y;
  float rise=smoothstep(.002,.113,h);
  float fall=1.-smoothstep(.063,.207+.076*urgency,h);
  vec2 drag=vec2(sin(2.73*seconds+h*31.),cos(4.99*seconds-25.*h));
  vec2 centre=point.xz-vec2(.093,.013)*h-h*.125*drag;
  vec2 dir=vec2(centre.x*.55+centre.y,centre.y*.51-centre.x);
  vec2 wind=vec2(textureLod(curl,vec2(dir.x*1.65+seconds*.054,h*1.2-seconds),.0).r,
                 textureLod(curl,vec2(-dir.y*1.36-seconds*.084,h-seconds*.876),.0).r)-.5;
  vec2 wandering=centre-wind*(.014+.097*rise);
  float width=.026+rise*.004;
  float radius=length(wandering)/width;
  float grain=textureLod(curl,wandering*3.44+vec2(seconds*.21,h*3.183-seconds*2.25),.0).r;
  float silk=smoothstep(.37,.746,grain+.87*wind.x-.55*wind.y);
  float plume=exp(-1.77*radius*radius);
  float ring=exp(-18.*(radius-.93)*(radius-.93));
  float outline=1.-smoothstep(.077,.102,max(abs(point.x),abs(point.z)));
  fog+=mix(.13*plume+.71*ring,plume+.2*ring,rise)*(.36+silk)*outline*fall*smoothstep(.001,.024,h);
  point+=ray*stride;
 }
 ALBEDO=vec3(.856,.833,.771);
 ALPHA=.59*(1.-exp(-fog*stride*mix(2.33,5.96,urgency)));
}
