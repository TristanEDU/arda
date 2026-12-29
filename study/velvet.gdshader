shader_type spatial;
render_mode cull_disabled;
uniform sampler2D silk : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D weave : source_color,filter_linear_mipmap,repeat_enable;
void fragment(){
 vec3 thread=texture(silk,UV).rgb;
 vec3 yarn=texture(weave,UV*vec2(3.03,6.92)).rgb;
 float raised=smoothstep(.047,.25,thread.r);
 float tooth=dot(yarn,vec3(.23,.48,.29))-.38;
 float fibre=clamp(dot(VIEW,NORMAL),.0,1.);
 float sheen=pow(1.-fibre,3.);
 float nap=dot(thread,vec3(.51,.41,.08))*.63+tooth*.74;
 vec2 bump=vec2(dFdx(nap),-dFdy(nap));
 vec3 velvet=thread*mix(vec3(1.68,2.04,1.65),vec3(1.411,1.369,1.194),raised);
 NORMAL=normalize(NORMAL-vec3(bump,.0)*.421);
 ALBEDO=velvet*COLOR.r*(1.+tooth*.57)+vec3(.009,.024,.032)*sheen;
 METALLIC=.198*raised;
 SPECULAR=.234+raised*.237;
 ROUGHNESS=.918-.396*raised;
 BACKLIGHT=velvet*.038;
 RIM=.172;
 RIM_TINT=.796;
}
