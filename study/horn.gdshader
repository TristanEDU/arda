shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D shell : source_color,filter_linear_mipmap,repeat_enable;
uniform float day=.5;
varying vec3 horn;
void vertex(){
 horn=VERTEX-vec3(2.887,.644,2.621);
}
void fragment(){
 float order=UV2.y;
 vec2 sample_at=UV*vec2(.27,.61)+vec2(.27,.071)*order;
 vec3 striae=texture(shell,sample_at).rgb;
 float line=texture(shell,sample_at*vec2(.68,2.6)+.047).g;
 float fat=clamp(.233+striae.r*3.62+line*1.13,.32,.967);
 float interior=sin(3.14159*UV.x);
 float rim=pow(abs(2.*UV.x-1.),6.);
 float flame=exp(-abs(horn.y+.011)*33.);
 float light=clamp(.178+1.14*flame+.154*interior-.36*rim,.0,1.);
 float amber=clamp(.572*light+.51*fat+.038*sin(order*4.),.0,1.);
 float stain=pow(1.-abs(dot(VIEW,NORMAL)),4.);
 vec3 tint=mix(vec3(.426,.053,.008),vec3(1.,.498,.096),amber);
 tint=mix(tint,vec3(1.,.885,.65),pow(amber,6.)*.79*light);
 EMISSION=tint*(.273+.85*light+.32*stain)*(.457+.51*fat)*(1.25-.26*day);
 ALBEDO=vec3(.083,.034,.009)*fat;
 ROUGHNESS=.273+.204*fat;
 METALLIC=.1;
}
