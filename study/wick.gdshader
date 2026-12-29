shader_type spatial;
render_mode unshaded,cull_back,blend_add,depth_draw_never,fog_disabled;
varying float rise;
varying float age;
void vertex(){
 age=dot(MODEL_MATRIX[3].xyz,vec3(17.6,8.1,12.03));
 float t=TIME;
 float v=VERTEX.y+.5;
 float wind=sin(age+t*6.3)*.14+sin(11.*t-age*.73)*.058+sin(t*2.4+age*.41)*.21;
 float height=.913+.085*sin(age+t*10.6)+.137*sin(age*.73+t*6.15);
 VERTEX.y=v*height-.5;
 VERTEX.xz*=(1.017-.773*v)*(.86+.142*sin(v*3.14159));
 VERTEX.x+=v*v*wind;
 VERTEX.z+=v*v*(.16*sin(t*8.13-age)+.154*sin(t*3.8+age));
 rise=v;
}
void fragment(){
 // Looking across the cone shortens the hot path. The thin upper
 // tip turns gold. The blue base leaves the burnt thread visible.
 float facing=abs(dot(NORMAL,VIEW));
 float lit=smoothstep(.026,.87,facing);
 float base=1.-smoothstep(.037,.243,rise);
 float belly=smoothstep(.144,.427,rise)*(1.-smoothstep(.587,1.,rise));
 float body=belly*(.153+.847*lit);
 float flicker=.94+.09*sin(TIME*9.41+age)+.043*sin(TIME*5.73-age);
 vec3 orange=vec3(1.236,.273,.015);
 vec3 gold=mix(orange,vec3(2.47,.948,.096),smoothstep(.061,.51,body));
 vec3 hot=mix(gold,vec3(3.088,1.712,.624),smoothstep(.44,.994,body));
 vec3 blue=mix(vec3(.029,.076,.417),vec3(.241,.096,.22),lit);
 ALBEDO=mix(hot,blue,base)*flicker;
 float depth=.146+.765*smoothstep(.03,.741,facing);
 depth*=.294+.706*smoothstep(.104,.419,rise);
 depth*=1.-.725*smoothstep(.77,1.,rise);
 ALPHA=smoothstep(.0,.047,rise)*depth;
}
