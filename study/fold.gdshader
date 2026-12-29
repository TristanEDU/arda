shader_type spatial;
render_mode cull_disabled;
uniform sampler2D sheets:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D fibre:hint_normal,filter_linear_mipmap,repeat_enable;
uniform vec3 wash:source_color=vec3(.98,.946,.832);
uniform float lift=.0;
varying vec3 pos;
void vertex(){
 pos=VERTEX;
}
void fragment(){
 vec3 surface=texture(sheets,UV).rgb;
 vec3 col=COLOR.rgb;
 vec2 grain=texture(fibre,pos.xz*4.938).xy*2.-1.;
 vec3 normal=normalize((FRONT_FACING?NORMAL:-NORMAL)+mat3(VIEW_MATRIX)*vec3(grain.x,.0,grain.y)*.238);
 NORMAL=normal;
 float ink=UV.y>.251&&UV.y<.725?.872:1.;
 float edge=smoothstep(.000,.008,pos.y);
 float shadow=smoothstep(.036,.069,length(pos.xz-vec2(.004,.009)));
 float tail=1.-smoothstep(.0,.0026,abs(abs(pos.x+.003)-.103));
 vec3 skin=surface*col*wash*(.841+.159*edge)*ink*(.35+.65*shadow);
 if(UV2.x>.75){
  skin=surface*col;
  METALLIC=.18;
 } else if(UV2.x>.11)skin*=1.-.19*tail;
 ALBEDO=skin;
 ROUGHNESS=.78+.132*grain.x;
 SPECULAR=.249;
 EMISSION=skin*(.115+.09*lift)*vec3(1.,.843,.674);
}
