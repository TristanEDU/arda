uniform sampler2D cast_day:source_color,filter_linear,repeat_disable;
uniform sampler2D cast_night:source_color,filter_linear,repeat_disable;
uniform bool silver=false;
uniform float scale=1.;
vec2 reflected(vec3 d){
 vec3 a=abs(d);
 vec2 tile;
 vec2 local;
 if(a.x>a.y && a.x>a.z){
  tile=vec2(d.x<0.?0.:2.,0.);
  local=vec2(sign(d.x)*d.z,-d.y)/a.x;
 }else if(a.z>a.y){
  tile=d.z<0.?vec2(1.,0.):vec2(0.,1.);
  local=vec2(-sign(d.z)*d.x,-d.y)/a.z;
 }else{
  tile=vec2(d.y>0.?1.:2.,1.);
  local=vec2(sign(d.y)*d.x,-d.z)/a.y;
 }
 return (tile+vec2(.5)+local*.499)/vec2(3.,2.);
}
vec3 reflect_room(vec3 d,float sun,float rose,float shade){
 vec2 st=reflected(d);
 vec3 view=mix(textureLod(cast_night,st,.0).rgb,textureLod(cast_day,st,.0).rgb,sun);
 return view*scale*mix(vec3(1.),vec3(1.16,.68,.39),rose*.67)*(1.-.38*shade);
}
