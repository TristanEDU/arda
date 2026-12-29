shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D timber : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec4 aging;

void vertex(){
 aging=COLOR;
}

float grain(vec2 point){
 return dot(texture(timber,point).rgb,vec3(.3,.6,.1));
}

void fragment(){
 // All four cuts are in one atlas. UV and tangent follow each physical face,
 // including the growth rings on the ends and the fibres along each split.
 vec3 wood=texture(timber,UV).rgb;
 vec2 d=1./vec2(textureSize(timber,0));
 vec2 rough=vec2(grain(UV-vec2(d.x,0.))-grain(UV+vec2(d.x,0.)),
                 grain(UV+vec2(0.,d.y))-grain(UV-vec2(0.,d.y)));
 float bark=1.-step(.5,UV.y);
 float cut=step(.5,UV.y)*step(.5,UV.x);
 vec3 raised=normalize(vec3(rough*(2.18+bark*2.43-cut*.74),1.));
 NORMAL_MAP=raised*.5+.5;
 NORMAL_MAP_DEPTH=.91;
 float lightness=dot(wood,vec3(.4,.5,.1));
 vec3 sap=vec3(1.,.82,.53)*(.09+.46*lightness);
 ALBEDO=mix(wood*aging.rgb,sap,aging.a*cut*.56);
 ROUGHNESS=clamp(.9-lightness*.156+bark*.06,.66,.98);
 SPECULAR=.23;
 AO=clamp(.73+lightness*.91,.69,1.);
}
