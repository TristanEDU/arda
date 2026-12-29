shader_type spatial;
uniform sampler2D relief: source_color, filter_linear_mipmap_anisotropic,repeat_disable;
uniform float band = 0.;
uniform bool stone=false;
float h(vec2 uv){return dot(texture(relief,uv).rgb,vec3(.32,.51,.17));}
void fragment(){
 vec2 uv=vec2(.008+UV.x*.984,band*.25+.004+UV.y*.242);
 vec3 tex=texture(relief,uv).rgb;
 vec2 dx=vec2(.00117,0.);
 float relief_height=h(uv);
 vec2 slope=vec2(h(uv-dx)-h(uv+dx),h(uv-dx.yx)-h(uv+dx.yx));
 NORMAL_MAP=vec3(.5+.71*slope,.99);
 NORMAL_MAP_DEPTH=1.47;
 ALBEDO=tex*(stone?vec3(.79,.887,.926):vec3(.82,.84,.8));
 METALLIC=stone?.012:smoothstep(.096,.324,relief_height)*.49;
 ROUGHNESS=stone?.82:.58;
 AO=mix(.59,.98,smoothstep(.005,.106,relief_height));
}
