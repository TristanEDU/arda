shader_type spatial;
render_mode cull_disabled,specular_disabled;

uniform sampler2D spruce: source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D canopy: source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float gust=.56;
uniform float wet=0.;
uniform float sun=1.;
uniform float cloud=0.;
uniform vec3 toward_sun;
varying vec3 slope;
varying float crown;

void vertex(){
 vec3 at=MODEL_MATRIX[3].xyz;
 float phase=at.x+at.z*.833;
 float sweep=.0074*sin(TIME*1.71+phase)+.0031*cos(TIME*3.1+phase*1.2);
 VERTEX.x+=gust*sweep*VERTEX.y*VERTEX.y;
 crown=VERTEX.y;
 slope=normalize(mat3(MODEL_MATRIX)*NORMAL);
}
void fragment(){
 bool core=UV.x>1.5;
 vec4 leaf=core?texture(canopy,UV-vec2(2.,0.)):texture(spruce,UV);
 vec3 fill=mix(vec3(.512,.811,.724),vec3(.981,.837,.56),COLOR.b*.728);
 float tip=smoothstep(.09,.957,crown);
 float transparent_edge=.64*tip+.188;
 vec3 n=normalize(slope);
 float incident=clamp(.161+.803*dot(n,toward_sun),.0,1.);
 float shade=mix(.56,1.,incident);
 float air=(1.-.279*wet)*(.681+.383*tip);
 vec3 needles=leaf.rgb*COLOR.rgb*fill*air*(core?.721:.989);
 ALBEDO=needles*shade;
 BACKLIGHT=needles*vec3(.414,.618,.376)*(.439+transparent_edge);
 EMISSION=needles*vec3(.084,.123,.146)*(.38+.716*sun)*(.88+.46*cloud);
 ALPHA=leaf.a;
 ALPHA_SCISSOR_THRESHOLD=core?.285:.172;
 ROUGHNESS=.95;
}
