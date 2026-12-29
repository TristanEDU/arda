#include "res://rest.gdshaderinc"
// The fourth component measures access to an extended opening above
// the table. The other three are contact across separate curved sheets.
uniform float day=1.;
vec2 work_light(vec3 point,int leaf){
 if(!has_rest || point.y<1.018 || point.y>1.302 ||
    abs(point.x)>1.916 || abs(point.z+.6)>.719)return vec2(1.);
 vec4 shadow=weight_at((point.xz+vec2(1.92,1.32))/vec2(3.84,1.44));
 float touch=shadow[leaf];
 float arch=shadow.a*day;
 float contact=exp(-1.605*touch-.181*arch);
 float air=clamp(1.-touch-.37*arch,.128,1.);
 return vec2(contact,air);
}
