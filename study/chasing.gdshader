shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;

// Faded hide on the backs of the little niches. The wavy copper stitches
// are pushed into the leather, leaving a small, dark hollow around them.
uniform sampler2D backing : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D hammered : hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D gilt : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform bool insert=false;
varying vec3 site;
void vertex(){
 site=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
 vec2 p=vec2(site.z,site.y);
 vec2 local=abs(UV-.5);
 vec2 pores=texture(hammered,p*1.464).rg*2.-1.;
 vec3 hide=texture(backing,p*1.067).rgb;
 float grain=texture(backing,p*3.7).r;
 float edge=max(local.x,local.y);
 float band=1.-smoothstep(.31,.493,edge);
 float seam=abs(edge-.439);
 float ridge=1.-smoothstep(.003,.009+fwidth(edge),seam);
 vec2 trim=vec2((local.x>local.y?UV.y:UV.x),.751+clamp((edge-.326)*.249/.13,.009,.24));
 float scroll=smoothstep(.088,.331,dot(texture(gilt,trim).rgb,vec3(.418,.436,.146)));
 scroll*=smoothstep(.32,.359,edge)*(1.-smoothstep(.423,.451,edge));
 vec3 cloth=insert?vec3(.016,.071,.056):vec3(.105,.041,.017);
 float dust=.486+1.74*hide.r+.493*grain;
 float tool=max(scroll,ridge*(.61+.28*grain));
 vec3 skin=mix(cloth*dust,vec3(.388,.175,.037)*dust,tool*.791);
 float light=.748+.433*band+.872*pow(clamp(2.57-site.y,.0,1.),3.)*smoothstep(1.71,2.,site.z);
 ALBEDO=skin;
 ROUGHNESS=.712+.161*grain-.224*tool;
 NORMAL=normalize(NORMAL+vec3(.053*pores,0.));
 METALLIC=.043+.291*tool;
 EMISSION=skin*vec3(.663,.495,.353)*light*(.627+.529*grain);
}
