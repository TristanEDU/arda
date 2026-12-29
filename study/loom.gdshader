shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
// Thick dyed wool. Upper corners fixed, the fringe follows the hem.
uniform sampler2D scene : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D warp : source_color, filter_linear_mipmap, repeat_enable;
uniform float gust=.62;
uniform float seed=0.;
uniform vec4 framing=vec4(0.,0.,1.,1.);
uniform vec3 yarn=vec3(.215,.144,.060);
void vertex(){
 float phase=TIME*.97+seed*.814;
 float v=min(UV.y,1.16);
 float free=v*v*(.89+.16*cos(UV.x*7.45+seed));
 float draft=.64*sin(phase-2.55*v)+.26*cos(phase*2.44+7.*UV.x-3.08*v)+.1*sin(phase*3.86-v*5.909);
 float flutter=free*draft*gust;
 VERTEX.z+=.033*flutter;
 VERTEX.x+=.007*flutter;
 VERTEX.y+=.006*flutter*flutter;
}
void fragment(){
 vec2 st=UV;
 float hem=COLOR.g;
 vec2 coords=framing.xy+clamp(st,vec2(0.),vec2(1.))*framing.zw;
 vec3 dye=texture(scene,coords).rgb;
 vec3 wool=texture(warp,st*vec2(5.4,10.8)).rgb;
 float speckle=dot(wool,vec3(.21,.5,.29));
 float grain=clamp(speckle-.383,-.31,.41);
 vec3 thread=mix(dye,yarn*(.42+COLOR.b*1.14),hem);
 thread*=.939+.44*grain;
 float height=dot(dye,vec3(.251,.609,.14))*.72+.52*grain;
 vec2 dd=vec2(dFdx(height),dFdy(height));
 float angle=clamp(abs(dot(VIEW,NORMAL)),.0,1.);
 float pile=pow(1.-angle,3.2);
 float occlusion=COLOR.r;
 vec3 cloth=thread*(.73+.051*pile)*occlusion;
 NORMAL=normalize(NORMAL-vec3(dd.x,-dd.y,.0)*.432*(1.-.8*hem));
 ALBEDO=cloth;
 BACKLIGHT=cloth*.074;
 RIM=.117;
 RIM_TINT=.84;
 AO=occlusion;
 ROUGHNESS=.985;
}
