shader_type spatial;
render_mode cull_disabled;
uniform sampler2D board:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D tooling:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D hide:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D pores:hint_normal,filter_linear_mipmap,repeat_enable;
varying vec3 spot;
void vertex(){
 spot=VERTEX;
}
void fragment(){
 vec2 p=vec2(spot.x+spot.z*.633,spot.y+spot.x*.182-spot.z*.917);
 vec3 skin=texture(hide,p*2.31).rgb;
 float fleck=texture(hide,p*.77).g;
 float crease=clamp(.51+2.86*skin.g+fleck*2.11,.34,1.49);
 vec3 grain=texture(pores,p*3.17).rgb*2.-1.;
 float part=UV2.x;
 vec3 dye=COLOR.rgb;
 if(part<1.5) {
  vec3 stamp=part<.5?texture(board,UV).rgb:texture(tooling,UV).rgb;
  float gold=smoothstep(.092,.374,stamp.r+.13*stamp.g);
  float gild=gold*min(1.,.49+fleck*4.+skin.g);
  ALBEDO=dye*stamp*mix(1.1,1.37,gild)*(.71+.27*crease);
  METALLIC=.22*gild;
  SPECULAR=.29+.289*gild;
  ROUGHNESS=.728-.188*gild-.137*fleck;
  // The gold embossing is shallow. Deliberately lose it at grazing angles.
  float height=stamp.g*.328+gold*.367;
  vec2 slope=vec2(dFdx(height),dFdy(height));
  NORMAL=normalize(NORMAL+vec3(slope*.638,0.)+mat3(VIEW_MATRIX)*grain*.21);
 }else if(part<2.5){
  ALBEDO=dye*crease;
  METALLIC=.018;
  ROUGHNESS=.781;
  NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*grain*.151);
 }else if(part<3.5){
  // A signature is a sewn group of folded sheets. Keep the fine fibres
  // under the pixel footprint when viewing an entire stack at a distance.
  float page=UV.y+.004*cos(UV.x*12.+UV2.y)+.002*cos(31.*UV.x+UV2.y);
  float dist=min(1.,abs(dFdy(page))+abs(dFdx(page)));
  float rough=.5+.5*abs(sin(page*57.4+sin(UV.x*7.)*.208));
  float leaf=.5+.5*cos(page*1027.35+.4*sin(page*145.))*exp(-dist*183.);
  float folded=pow(.5+.5*sin(page*93.718+UV2.y*.81),6.)*exp(-dist*23.);
  float edge=smoothstep(.0,.12,min(UV.y,1.-UV.y));
  float burnt=1.-smoothstep(.0,.139,min(UV.x,1.-UV.x));
  vec3 paper=vec3(.914,.771,.536);
  paper*=.761+.226*rough+.123*leaf-.317*folded;
  paper*=.62+edge*.412-burnt*.14;
  ALBEDO=paper*dye*(.77+.194*crease);
  NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(grain.x*.201,folded*.62,.09*grain.y));
  ROUGHNESS=.87;
 }else{
  ALBEDO=dye*(.53+.37*crease);
  METALLIC=.64;
  ROUGHNESS=.391+.134*skin.r;
 }
}
