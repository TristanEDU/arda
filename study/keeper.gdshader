shader_type spatial;
render_mode cull_disabled;
uniform sampler2D cloth: source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float gust=.5;
uniform float lantern=.0;
uniform vec3 bulb=vec3(.0);
varying vec3 here;
void vertex(){
 if(UV2.x>.5){
  float p=VERTEX.z*13.+6.*VERTEX.y;
  float flutter=sin(p+TIME*3.1)+.418*cos(8.6*TIME-1.23*p);
  VERTEX.x-=gust*UV2.y*UV2.y*(.064+.043*flutter);
  VERTEX.z+=gust*.037*flutter*UV2.y;
 }
 here=VERTEX;
}
void fragment(){
 if(dot(NORMAL,VIEW)<.0) NORMAL=-NORMAL;
 float yarn=.953+.047*cos(76.*UV.x+UV.y*77.);
 vec3 dye=pow(COLOR.rgb,vec3(2.14))*yarn;
 if(COLOR.a>.17 && COLOR.a<.28){
  vec3 silk=texture(cloth,vec2(UV.y,1.-UV.x)).rgb;
  dye=mix(dye,silk*vec3(1.548,1.783,1.577),.82);
  RIM=.172;
  RIM_TINT=.675;
 }
 bool brass=COLOR.a>.45 && COLOR.a<.75;
 ALBEDO=dye;
 ROUGHNESS=brass?.44:.821;
 METALLIC=brass?.81:.0;
 float near_lamp=1.-smoothstep(.06,.672,length(here-bulb));
 float glass=1.-smoothstep(.034,.119,abs(here.y-bulb.y));
 EMISSION=COLOR.a>.8?dye*lantern*(.749+glass*1.43):dye*vec3(1.,.451,.134)*lantern*near_lamp*.736;
}
