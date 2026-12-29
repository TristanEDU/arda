shader_type spatial;
uniform sampler2D faces:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float which;
uniform vec2 chosen;
void fragment(){
 vec2 d=(UV-vec2(.5))*vec2(2.,-2.);
 vec2 st=vec2((which+UV.x)*.5,UV.y);
 vec3 field=texture(faces,st).rgb;
 float gild=smoothstep(.094,.39,field.r);
 float center=length(d-.619*chosen);
 float selected=1.-smoothstep(.24,.43,center);
 float edge=1.-smoothstep(.902,.99,length(d));
 float c=dot(field,vec3(.23,.61,.16));
 vec2 tilt=vec2(dFdx(c),dFdy(c));
 NORMAL=normalize(NORMAL+vec3(-tilt.x,tilt.y,0.)*.314+vec3(d*.085,.0));
 METALLIC=.26+.39*gild;
 SPECULAR=.463;
 ROUGHNESS=.44+.175*gild;
 ALBEDO=field*(.818+.174*edge);
 EMISSION=field*(.088+.117*gild+.351*selected)*edge;
}
