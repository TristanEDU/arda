shader_type spatial;

// Rough-cut a mesh along the carving's large forms. Keep the smaller tool
// marks in its tangent normals. Rest the four edges on the bed of mortar.
uniform sampler2D panel: source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D flakes: source_color, filter_linear_mipmap_anisotropic,repeat_enable;
uniform float projection=.062;
float level(vec3 col){return dot(col,vec3(.27,.59,.14));}
float cut(vec2 uv){
 float c=level(textureLod(panel,uv,3.8).rgb);
 float b=level(textureLod(panel,uv,5.25).rgb);
 vec2 edge=min(uv,1.-uv);
 float bed=smoothstep(.001,.021,min(edge.x,edge.y));
 return bed*(.54*smoothstep(.066,.406,c)+.28*smoothstep(.062,.274,b)+.18*c);
}
void vertex(){
 VERTEX+=NORMAL*projection*cut(UV);
}
void fragment(){
 vec3 tex=texture(panel,UV).rgb;
 vec2 scale=vec2(.0021,0.);
 float shade=level(tex);
 float depth=smoothstep(.023,.167,shade);
 vec2 slope=vec2(
   level(texture(panel,UV-scale).rgb)-level(texture(panel,UV+scale).rgb),
   level(texture(panel,UV-scale.yx).rgb)-level(texture(panel,UV+scale.yx).rgb));
 vec3 stone=texture(flakes,UV*.95).rgb;
 float medal=1.-smoothstep(.039,.061,length(UV-vec2(.474,.435)));
 float gold=smoothstep(.128,.28,tex.r-tex.b)*medal;
 vec3 base=mix(vec3(shade),tex,.65);
 float mottled=clamp(.71+level(stone)*1.04,.74,1.05);
 ALBEDO=mix(base*vec3(1.001,.879,.778)*mottled,vec3(.91,.56,.135),gold*.83);
 ROUGHNESS=mix(.895,.361,gold);
 NORMAL_MAP=vec3(.5+slope*.419,1.);
 NORMAL_MAP_DEPTH=.94;
 METALLIC=.015+gold*.468;
 EMISSION=.055*gold*vec3(.931,.554,.176);
 AO=mix(.61,.986,depth);
}
