shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float falloff=1.;
void fragment(){
 vec2 xy=(UV-.5)*vec2(.144,.205);
 float body=length((xy-vec2(.0,.013))/vec2(.051,.087));
 float toes=length((vec2(abs(xy.x),xy.y)-vec2(.0095,-.01))/vec2(.012,.026));
 float d=.49*(1.-smoothstep(.0,1.,body));
 d+=.361*(1.-smoothstep(.0,1.,toes));
 ALBEDO=vec3(.031,.012,.006);
 ALPHA=d*falloff;
}
