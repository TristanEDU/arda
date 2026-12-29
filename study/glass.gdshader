shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pieces:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float daylight=.92;
void fragment(){
 vec3 chip=texture(pieces,UV).rgb;
 vec2 p=UV-.5;
 float depth=clamp(1.23-dot(p,p)*1.23,.1,1.05);
 float lead=1.-smoothstep(.007,.074,chip.g+.263*chip.b);
 ALBEDO=chip*.197;
 EMISSION=chip*depth*(.289+daylight*.934)*(1.-.781*lead);
 ROUGHNESS=.376+.329*lead;
 METALLIC=lead*.4;
}
