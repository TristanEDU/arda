shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D canopy:source_color,filter_linear_mipmap,repeat_disable;
void fragment(){
 vec4 tree=texture(canopy,UV);
 vec3 tint=mix(vec3(.561,.756,.772),vec3(1.22,1.029,.68),COLOR.g);
 ALBEDO=tree.rgb*tint*COLOR.r;
 ALPHA=tree.a;
 ALPHA_SCISSOR_THRESHOLD=.261;
 ROUGHNESS=.902;
 BACKLIGHT=tree.rgb*vec3(.49,.593,.41)*COLOR.b;
}
