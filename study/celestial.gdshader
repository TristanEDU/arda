shader_type spatial;
render_mode cull_disabled;
uniform sampler2D sky:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
void fragment(){
 vec3 color=texture(sky,UV).rgb;
 float gold=smoothstep(.107,.47,color.g+.203*color.r);
 float radial=length(UV-.5);
 float letters=smoothstep(.385,.41,radial)*(1.-smoothstep(.446,.47,radial));
 ALBEDO=color*mix(vec3(.83,.977,1.21),vec3(.94,.791,.572),gold)*(1.-letters*.751);
 EMISSION=ALBEDO*(.22+.18*gold);
 ROUGHNESS=.54-.19*gold;
 METALLIC=.18+.53*gold;
}
