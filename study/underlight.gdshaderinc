// Two radii of ambient occlusion and access to the window and lamps,
// sampled where the member actually sits in the assembled room.
varying vec4 exposed;
vec3 relief_light(vec4 factors,float outside){
 vec2 local=factors.xy;
 float cavity=exp(-local.x*.995-local.y*1.122);
 float daylight=factors.z*outside;
 float fire=clamp((factors.a-.17)*1.51515,.0,1.);
 vec3 reach=daylight*vec3(.153,.239,.36)+fire*vec3(.451,.241,.092);
 return cavity*(vec3(1.047)+reach);
}
