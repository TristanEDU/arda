shader_type spatial;
render_mode cull_disabled;
uniform float gust=1.;
uniform sampler2D spruce: source_color,filter_linear_mipmap,repeat_disable;
void vertex(){
 float phase=MODEL_MATRIX[3].x+MODEL_MATRIX[3].z*.833;
 float sweep=.006*sin(TIME*1.71+phase)+.003*cos(TIME*3.1+phase*1.2);
 VERTEX.x+=gust*sweep*VERTEX.y*VERTEX.y;
}
void fragment(){
 vec4 needles=texture(spruce,UV);
 ALBEDO=needles.rgb*COLOR.rgb*vec3(.66,.82,.936);
 BACKLIGHT=needles.rgb*vec3(.43,.41,.33);
 EMISSION=needles.rgb*vec3(.015,.033,.056);
 ALPHA=needles.a;
 ALPHA_SCISSOR_THRESHOLD=.37;
 ROUGHNESS=.81;
}
