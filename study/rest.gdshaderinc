// R/G are tight and broad hemisphere occlusion. B/A are occlusion
// towards the arches and towards the fire on the floor, or incidence
// on the survey paper when this is the much smaller coffer chart.
uniform sampler2D resting:filter_linear_mipmap_anisotropic,repeat_disable;
uniform bool has_rest=false;
vec4 weight_at(vec2 uv){
 return has_rest?texture(resting,uv):vec4(0.);
}
