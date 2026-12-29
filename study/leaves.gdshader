shader_type spatial;
render_mode cull_disabled;
uniform sampler2D atlas : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float tile=.328;
uniform float gust=1.;
uniform bool canopy=false;
varying float light;
void vertex(){
 vec3 p=MODEL_MATRIX[3].xyz;
 float phase=p.x*1.31+p.z*.913+p.y*2.15;
 float wind=gust*(.063*sin(TIME*1.8+phase)+.024*sin(TIME*4.2-2.*phase));
 if(canopy){
  // A gust travels up the shoots. The petiole stays at the node.
  wind+=.048*gust*sin(2.78*TIME+p.x*.63-p.y+p.z*1.44);
  NORMAL=normalize(NORMAL+vec3(-wind,0.,.0)*UV.y);
 }
 VERTEX.z+=wind*UV.y*UV.y*INSTANCE_CUSTOM.b;
 VERTEX.x+=wind*.42*UV.y*INSTANCE_CUSTOM.b;
 light=INSTANCE_CUSTOM.a;
 UV=INSTANCE_CUSTOM.xy+(UV-.5)*tile;
}
void fragment(){
 vec4 leaf=texture(atlas,UV);
 if(!FRONT_FACING) NORMAL=-NORMAL;
 ALBEDO=leaf.rgb*vec3(.74,.85,.67)*light;
 ALPHA=leaf.a;
 ALPHA_SCISSOR_THRESHOLD=.46;
 ROUGHNESS=.782;
 SPECULAR=.18;
 BACKLIGHT=leaf.rgb*.421*light;
 if(canopy){
  ALBEDO=leaf.rgb*vec3(.79,.825,.736)*light;
  BACKLIGHT=ALBEDO*.29;
  ROUGHNESS=.763;
  SPECULAR=.166;
  ALPHA_SCISSOR_THRESHOLD=.397;
 }
}
