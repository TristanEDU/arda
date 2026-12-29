shader_type spatial;
render_mode cull_disabled,unshaded,fog_disabled;

uniform sampler2D canopy:source_color,filter_linear_mipmap,repeat_disable;
uniform float sun=1.;
uniform float low=0.;
uniform float ray=1.;
uniform float wet=0.;
uniform float cloud=0.;
uniform float veils=0.;
uniform vec4 morning;
uniform vec3 evening;
uniform vec3 toward_sun;

varying vec3 pos;
varying vec3 slope;
varying vec2 access;
void vertex(){
 float breeze=.029+.164*cloud+.062*veils;
 float length2=UV2.y*UV2.y;
 float gust=sin(TIME*1.822+VERTEX.x*.135+VERTEX.z*.27)+.316*cos(TIME*3.675+VERTEX.z*.589);
 VERTEX.x+=breeze*length2*gust;
 pos=VERTEX;
 slope=NORMAL;
 access=vec2(CUSTOM0.r,dot(vec4(CUSTOM0.gba,CUSTOM1.r),morning)+dot(CUSTOM1.gba,evening));
}
void fragment(){
 vec4 leaf=texture(canopy,UV);
 float birch=smoothstep(.741,.75,UV.x);
 vec3 needles=leaf.rgb*mix(vec3(.306,.517,.381),vec3(.864,.632,.271),birch);
 float sky=access.x;
 vec3 normal=normalize(slope);
 float light=pow(max(.0,dot(toward_sun,normal)),.72);
 float translucence=.071+.316*UV2.y;
 vec3 sunward=mix(vec3(1.193,1.109,.903),vec3(1.629,.938,.613),low);
 vec3 ambient=mix(vec3(.193,.244,.317),vec3(.185,.251,.347),cloud)*(.36+.67*sky);
 vec3 direct=sunward*ray*access.y*(translucence+.94*light);
 vec3 bark=needles*UV2.x*(ambient+direct)*(1.-wet*.228);
 vec3 dist=mix(vec3(.007,.02,.044),vec3(.252,.381,.542),sun);
 vec3 shade=mix(needles*vec3(.018,.059,.114),bark,sun);
 float depth=distance(CAMERA_POSITION_WORLD,pos);
 float blue=(1.-exp(-depth*(.00104+.0017*cloud+.0037*veils)))*.483;
 ALBEDO=mix(shade,dist,blue);
 ALPHA=leaf.a;
 ALPHA_SCISSOR_THRESHOLD=.217;
}
