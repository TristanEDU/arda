shader_type spatial;
uniform sampler2D flowers:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D tooth:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D glaze:source_color,filter_linear_mipmap,repeat_enable;
varying vec3 point;
void vertex(){ point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment(){
 vec2 p=vec2(point.y*1.187,point.z*.991+point.x*.807);
 float mottling=texture(glaze,p*2.541).g;
 vec3 design=texture(flowers,UV).rgb;
 float cobalt=(design.b-design.r)*.5+.5*abs(.54-design.g);
 float ink=smoothstep(.076,.27,cobalt);
 float t=point.y-2.23;
 float edge=1.-smoothstep(.001,.004,min(abs(t-.378),abs(t-.031)));
 vec3 body=mix(vec3(.009,.021,.037),vec3(.039,.081,.102),mottling*1.43);
 vec3 petal=mix(vec3(.096,.114,.123),vec3(.289,.278,.19),mottling);
 ALBEDO=mix(mix(body,petal,ink*(.173+.711*mottling)),vec3(.353,.204,.069),edge);
 NORMAL_MAP=texture(tooth,UV).xyz;
 NORMAL_MAP_DEPTH=.582;
 ROUGHNESS=.299+.158*mottling;
 SPECULAR=.547;
 METALLIC=.28*edge;
 RIM=.151;
 RIM_TINT=.887;
}
