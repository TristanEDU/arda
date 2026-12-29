shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;

uniform sampler2D frieze : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D wear : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D mill : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D forge : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D pits : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
#include "res://underlight.gdshaderinc"
uniform float day=.5;
varying vec3 site;
void vertex(){
 exposed=CUSTOM0;
 site=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec3 timber=texture(frieze,UV).rgb;
 vec2 dust_uv=vec2(.714*site.x+.631*site.z,.256*site.y-.347*site.z+.171*site.x);
 float dust=texture(wear,dust_uv).r;
 float stain=texture(wear,dust_uv*3.1).r;
 float carved=1.-step(.33333,UV.y)+step(.66667,UV.y);
 float grain=dot(timber,vec3(.46,.48,.06));
 float pigment=smoothstep(.062,.42,grain);
 float patina=clamp(.773+.41*dust+.73*stain,.55,1.18);
 float ferrule=UV2.y;
 float fixed_metal=smoothstep(.09,.31,ferrule);
 float rubbed=smoothstep(.38,.77,pigment+.32*dust);
 float top=clamp(dot(mat3(INV_VIEW_MATRIX)*NORMAL,vec3(0.,1.,0.)),.0,1.);
 float gold=carved*.34*rubbed;
 // Mill scale stays continuous across a bent flange. A separate, finer
 // map breaks up the surface between the shallow hammer marks.
 const vec3 u=vec3(.752,.103,.658);
 const vec3 v=vec3(-.408,.782,.345);
 vec2 cut=vec2(dot(site,u),dot(site,v))*.9761;
 vec3 oxide=texture(mill,cut).rgb;
 vec2 hardness=texture(forge,cut).rg;
 vec3 freckles=texture(mill,cut.yx*6.46+vec2(.286,.414)).rgb;
 vec2 hammer=(texture(pits,cut).rg*2.-1.)*2.486;
 float scour=clamp(.55*oxide.g*11.+.36*freckles.r*9.+.71*(.86-hardness.y),.0,1.);
 float bare=smoothstep(.136,.773,scour);
 vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
 float rolled=smoothstep(.087,.31,1.-max(max(abs(n.x),abs(n.y)),abs(n.z)));
 float finger=smoothstep(.67,1.,abs(top))*.27+rolled*.51;
 vec3 iron=mix(vec3(.098,.083,.071),vec3(.192,.178,.148),stain);
 vec3 bronze=mix(vec3(.179,.081,.031),vec3(.462,.244,.089),dust);
 vec3 bright=mix(vec3(.582,.353,.097),vec3(.784,.534,.218),stain);
 vec3 stock=mix(iron,bronze,smoothstep(.377,.62,ferrule));
 stock=mix(stock,bright,smoothstep(.69,.98,ferrule));
 float verdigris=smoothstep(.031,.148,oxide.r-freckles.g*.688+(.98-hardness.x)*.358);
 vec3 tarnish=mix(oxide*.748,vec3(.021,.057,.046)*(.596+4.*freckles.g),
                 smoothstep(.446,.622,ferrule)*verdigris);
 float oil=clamp(.412+.731*bare+.31*finger,.26,.97);
 stock=mix(tarnish,stock*(1.016+7.64*freckles.r+4.43*oxide.g),oil);
 stock+=stock*pow(max(.0,1.-dot(VIEW,NORMAL)),3.)*.68;
 vec3 wood=timber*vec3(.859,.718,.565);
 wood=mix(wood,vec3(.50,.283,.098)*pigment,gold*.46);
 float print_wear=smoothstep(.013,.088,oxide.g+.43*freckles.g);
 wood*=.89+.21*print_wear;
 vec3 base=mix(wood,stock,fixed_metal)*patina*UV2.x;
 ALBEDO=base+vec3(.033,.026,.018)*top*(.17+.86*dust);
 if(exposed.w>.086 && exposed.w<.921){
  vec3 lit=relief_light(exposed,day);
  ALBEDO*=mix(lit,sqrt(lit),fixed_metal*.486);
  // Soft grazing glints on the crown of a curved metal band. The
  // two light paths are independent of the motion of the camera.
  vec3 eye=normalize(CAMERA_POSITION_WORLD-site);
  vec3 to_window=normalize(vec3(.743,2.894,-5.42)-site);
  vec3 to_flame=normalize(vec3(-4.388,.861,.125)-site);
  vec3 bounce=reflect(-eye,normalize(n+u*hammer.x+v*hammer.y));
  float arch=pow(max(.0,dot(bounce,to_window)),8.)*exposed.b*day;
  float fire=pow(max(.0,dot(bounce,to_flame)),13.)*max(.0,exposed.a-.17);
  float fresnel=pow(max(.0,1.-abs(dot(eye,n))),2.);
  EMISSION=fixed_metal*sqrt(max(vec3(.0),stock))*(.51+.68*fresnel)
           *(vec3(.194,.269,.333)*arch+vec3(.269,.111,.046)*fire);
  AO=1.-clamp(exposed.g*.66+exposed.r*.37,.0,.74);
  AO_LIGHT_AFFECT=.14;
 }
 METALLIC=mix(.021+gold,.387+.521*oil,fixed_metal);
 float ferrous=.609+.71*(hardness.y-.71)-.296*oil-.084*finger;
 ROUGHNESS=clamp(mix(.788-.182*rubbed+.104*stain+.073*top,ferrous,fixed_metal),.244,.934);
 // Physical gradient of the relief in the current cutting plane. The
 // coves themselves are swept geometry and still catch the silhouette.
 float relief=(.0021+.0041*carved)*sqrt(grain+.006)*mix(1.,.21,fixed_metal)+.00061*stain;
 vec3 dx=dFdx(VERTEX);
 vec3 dy=dFdy(VERTEX);
 vec3 au=cross(dy,NORMAL);
 vec3 av=cross(NORMAL,dx);
 float area=dot(dx,au);
 vec3 slope=sign(area)*(dFdx(relief)*au+dFdy(relief)*av)/max(abs(area),1.e-9);
 vec3 scratches=mat3(VIEW_MATRIX)*(u*hammer.x+v*hammer.y);
 NORMAL=normalize(NORMAL-slope/(1.+.87*length(slope))+scratches*(.17+.867*fixed_metal));
}
