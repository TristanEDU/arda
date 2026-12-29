shader_type spatial;
render_mode cull_disabled;
uniform sampler2D thread:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D plaid:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform bool hearth=false;
void fragment(){
 vec3 weave=texture(plaid,UV).rgb;
 vec3 nap=texture(thread,UV*vec2(3.7,2.)).rgb;
 float fleck=dot(nap*.75+weave,vec3(.29,.59,.12));
 ALBEDO=weave*(1.91+.77*fleck);
 if(hearth){
  // The same wool as the traveller’s roll. Worn slate on the seat,
  // the original selvedge and red stitching at the two ends.
  float end=smoothstep(.037,.069,min(UV.x,1.-UV.x));
  float hem=1.-smoothstep(.0,.037,min(UV.y,1.-UV.y));
  vec3 wool=vec3(.76,.976,1.21)*(.192*weave.g+weave);
  wool+=nap*.034+vec3(.039,.024,.007)*hem;
  ALBEDO=mix(weave*1.41,wool*(1.47+fleck),end)*COLOR.r;
 }
 NORMAL=normalize(NORMAL-vec3(dFdx(fleck),-dFdy(fleck),0.)*.54);
 RIM=.138;
 RIM_TINT=.74;
 ROUGHNESS=.919;
}
