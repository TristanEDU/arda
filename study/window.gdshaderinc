uniform sampler3D air_lux : filter_linear, repeat_disable;
uniform bool air_ready=false;
uniform vec3 air_origin;
uniform vec3 air_span;
uniform vec2 block;
uniform vec4 weights;
uniform vec3 toward_sun;
uniform float afterglow=.0;

float day_at(vec3 p){
 // Keep the interpolation footprint inside this brick, including draft bakes.
 vec3 half_cell=vec3(1.5,1.,.5)/vec3(textureSize(air_lux,0));
 vec3 where=clamp((p-air_origin)/air_span,half_cell,1.-half_cell);
 where.xy=(where.xy+block)/vec2(3.,2.);
 return dot(textureLod(air_lux,where,.0),weights);
}
