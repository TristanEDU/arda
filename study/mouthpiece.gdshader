shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;

// The chasing follows the changing circumference, swelling with the bore.
uniform sampler2D scroll : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D metal : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D pits : hint_normal,filter_linear_mipmap,repeat_enable;
varying vec3 p;

void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
 vec2 uv=vec2(p.z+.67*p.x,p.y+.112*p.z-.646*p.x);
 float u=UV.x;
 float v=UV.y;
 vec3 d=texture(metal,uv*2.18).rgb;
 vec2 hammer=texture(pits,uv*5.84).rg-.5;
 float polish=texture(metal,uv.yx*5.47).r;
 float groove=1.-smoothstep(.073,.214,d.r+.163*length(hammer));
 float first=step(.192,u)*(1.-step(.397,u));
 float second=step(.49,u)*(1.-step(.651,u));
 float edge=step(.887,u)*(1.-step(.953,u));
 float t=first*(u-.192)/.205+second*(u-.49)/.161+edge*(u-.887)/.066;
 vec2 cut=vec2(fract(v*(2.+2.*edge)),(2.*(1.-second)+.07+.86*t)/3.);
 vec3 leaf=texture(scroll,cut).rgb;
 float line=dot(leaf,vec3(.274,.596,.13));
 float inset=max(first,max(second,edge));
 float nib=smoothstep(.072,.205,line)*inset;
 float wells=smoothstep(.139,.341,line)*inset;
 vec3 alloy=mix(vec3(.241,.104,.043),vec3(.499,.221,.071),polish);
 alloy*=.946-.231*inset+.158*sin(54.*u);
 alloy=mix(alloy,vec3(.017,.04,.036),inset*.376+groove*.334);
 vec3 plate=mix(alloy,vec3(.709,.412,.143),nib);
 vec3 n=FRONT_FACING?NORMAL:-NORMAL;
 vec3 pix=vec3(hammer*.236,.018*groove);
 vec2 perturb=vec2(dFdx(line),dFdy(line))*.42*inset;
 n=normalize(n+mat3(VIEW_MATRIX)*pix-vec3(perturb,0.));
 vec3 shine=reflect(-VIEW,n);
 float window=pow(max(0.,dot(shine,normalize(vec3(-.615,.59,.517)))),16.);
 float lamp=pow(max(0.,dot(shine,normalize(vec3(.51,.347,.73)))),39.);
 float age=.639+.891*polish-.19*groove;
 ALBEDO=plate*age;
 NORMAL=n;
 ROUGHNESS=.407-.145*wells+.235*groove-.07*polish;
 METALLIC=.713+.127*nib-.341*groove;
 SPECULAR=.547;
 EMISSION=plate*age*vec3(.182,.156,.111)+(.131*window+.29*lamp)*vec3(.912,.685,.419);
}
