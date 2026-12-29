shader_type spatial;
render_mode cull_disabled;
uniform float sun = 1.;
uniform sampler2D flecks : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 source;

void vertex(){
 source = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz - vec3(0.,4.33,-2.65);
}
void fragment(){
 float facing = abs(dot(NORMAL,VIEW));
 float glaze = 1.-facing;
 vec3 material = texture(flecks, UV*2.).rgb;
 float stain = smoothstep(.018,.135,material.r);
 float soot = 1.-smoothstep(.03,.38,source.y);
 float warmth = (.894-.698*sun)*(.85+.78*stain)*(.56+.49*facing);
 float film = clamp(1.-smoothstep(.11,.42,abs(source.y-.052)),.06,1.);
 vec3 amber = mix(vec3(.89,.316,.05),vec3(1.,.733,.294),film*soot*.67);
 ALBEDO = .043*vec3(1.,.501,.206)*(.19+stain);
 EMISSION = amber*warmth*film+vec3(.163,.072,.044)*glaze;
 METALLIC = .106;
 ROUGHNESS = .237+.13*stain;
 ALPHA = .928;
}
