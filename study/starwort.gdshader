shader_type spatial;
render_mode cull_disabled;
void vertex(){
 vec3 p=VERTEX;
 float outdoors=1.-step(-6.5,p.z);
 float w=mix(.009,.031,outdoors)*smoothstep(mix(.922,.491,outdoors),mix(1.37,1.26,outdoors),p.y);
 float gust=sin(1.57*TIME+1.66*p.x+.74*p.y)+.281*sin(3.18*TIME+1.39*p.z);
 VERTEX.x+=gust*w;
 VERTEX.z+=w*.43*sin(TIME*2.174+2.1*p.z+1.7*p.x);
}
void fragment(){
 vec3 c=COLOR.rgb;
 float rib=abs(UV.x-.5);
 if(UV.x>-.005){
  float vein=1.-smoothstep(.0,.045,rib);
  float lines=sin(148.*rib+3.5*UV.y+3.*sin(UV.y*3.14));
  c*=.963+.037*lines+vein*.19;
 }
 if(dot(NORMAL,VIEW)<.0) NORMAL=-NORMAL;
 ALBEDO=c;
 BACKLIGHT=c*.432;
 ROUGHNESS=.722;
 SPECULAR=.3;
}
