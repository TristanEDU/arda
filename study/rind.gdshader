shader_type spatial;
render_mode cull_disabled;
uniform sampler2D wood:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
void fragment(){
 // Alternate the seam across consecutive lengths of bark. Follow the
 // sweep on a bent branch so the grain also changes direction.
 vec2 st=vec2(UV.x,1.-abs(mod(UV.y,2.)-1.));
 vec3 bark=texture(wood,.012+st*.473).rgb;
 vec3 hue=mix(vec3(.899,.938,.923),vec3(.791,.53,.366),COLOR.b);
 hue*=mix(vec3(1.),vec3(.816,1.27,.774),smoothstep(.871,1.,COLOR.g));
 vec3 c=(bark*1.123+vec3(.052,.041,.034))*hue*COLOR.r;
 ALBEDO=c;
 ROUGHNESS=.931;
 SPECULAR=.193;
}
