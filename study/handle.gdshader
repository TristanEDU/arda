shader_type spatial;
render_mode cull_disabled;
uniform vec3 copper:source_color;
uniform sampler2D hammered:hint_normal,filter_linear_mipmap,repeat_enable;
void fragment(){
 vec3 p=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
 vec2 g=texture(hammered,vec2(p.x+p.z,p.y-p.z)*5.276).xy*2.-1.;
 vec3 n=normalize(NORMAL+vec3(g,.0)*.161);
 NORMAL=n;
 float k=clamp(1.-abs(dot(VIEW,n)),.0,1.);
 float key=pow(max(.0,dot(reflect(-VIEW,n),normalize(vec3(-.5,.72,.417)))),11.);
 ALBEDO=copper*(.51+.34*g.y);
 ROUGHNESS=.336+.183*g.x;
 METALLIC=.788;
 EMISSION=copper*(.163+.26*k+.528*key);
}
