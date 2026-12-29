shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D cloth:source_color,filter_linear_mipmap,repeat_disable;
varying vec4 state;
void vertex(){
 state=INSTANCE_CUSTOM;
 float free=UV.y*UV.y;
 float phase=MODEL_MATRIX[3].x*3.71;
 float air=TIME*1.41-.88*UV.x+phase-4.1*UV.y;
 VERTEX.z+=.071*free*sin(air)+.019*UV.y*cos(2.1*air);
 VERTEX.x+=.041*free*cos(air*.85);
 VERTEX.y-=pow(abs(UV.x-.5)*2.,1.45)*.161*UV.y;
}
void fragment(){
 float here=state.r;
 float lit=state.g;
 float hover=state.b;
 vec2 uv=UV;
 vec3 thread=texture(cloth,vec2(.006+.319*uv.x,.003+.983*uv.y)).rgb;
 float knot=dot(thread,vec3(.31,.61,.08));
 vec3 dye=mix(vec3(.092,.019,.014),vec3(.008,.067,.077),lit);
 dye=mix(dye,vec3(.277,.053,.012),here);
 dye=mix(dye,vec3(.452,.023,.004),state.a);
 float edge=min(min(uv.x,1.-uv.x)*.664,min(uv.y,1.-uv.y));
 float braid=1.-smoothstep(.005,.014,abs(edge-.024));
 float stitch=1.-smoothstep(.002,.009,abs(edge-.056));
 float crest=smoothstep(.181,.363,distance(uv,vec2(.5,.397)));
 float fringe=smoothstep(.758,.938,uv.y);
 float pattern=clamp(smoothstep(.078,.556,knot)*crest*.79+.35*stitch+braid+.3*fringe,0.,1.);
 vec3 gold=vec3(.661,.404,.164);
 vec3 silk=mix(dye*(.876+.288*knot),gold,pattern);
 float fold=.816+.122*cos(uv.x*16.+uv.y*1.42)+.161*uv.y;
 ALBEDO=silk*fold;
 EMISSION=fold*silk*(.114+hover*.768)+pattern*(hover*.774+here*.133+state.a*.365)*gold;
 ROUGHNESS=.936;
}
