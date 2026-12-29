shader_type spatial;
render_mode unshaded,fog_disabled;

uniform sampler2D vein: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D schist: source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D broken: source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D faults:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform float sun=1.;
uniform float low=0.;
uniform float ray=1.;
uniform float wet=0.;
uniform float cloud=0.;
uniform float veils=0.;
uniform vec4 morning;
uniform vec3 evening;
uniform vec3 toward_sun;

varying vec3 pos;
varying vec3 slope;
varying vec2 access;
void vertex(){
 pos=VERTEX;
 slope=NORMAL;
 access=vec2(CUSTOM0.r,dot(vec4(CUSTOM0.gba,CUSTOM1.r),morning)+dot(CUSTOM1.gba,evening));
}
void fragment(){
 vec3 n=normalize(slope);
 float altitude=pos.y;
 float depth=distance(CAMERA_POSITION_WORLD,pos);
 float reach=smoothstep(106.,592.,depth);
 float rift=UV.x;
 float shelf=UV.y;
 float strata=UV2.y;
 // Tangled veins follow each outcrop. Break the snow line against the
 // mineral face, allowing deep snow to settle on the gentler slopes.
 vec3 seam=vec3(pos.x,.85*pos.y+pos.z*.19,-pos.z);
 vec2 fold=vec2(dot(seam.xz,vec2(.38,.92)),dot(seam,vec3(.55,1.36,-.28)));
 vec2 face=fold*.049;
 vec3 rock=texture(schist,face*.92).rgb;
 vec3 stone=texture(vein,face*.736+pos.xz*.017).rgb;
 vec3 detail=texture(broken,fold*vec2(.233,.139)).rgb;
 float fissure=clamp(.624+rock.g*.83+stone.r*.67+detail.g*1.51,.6,1.667);
 float clean=clamp(strata*.317+shelf*.283+rock.b,.0,1.);
 vec3 face_color=mix(vec3(.087,.113,.147),vec3(.241,.203,.144),clean)*fissure;
 float sky=clamp(access.x*1.12,.0,1.);
 float scree=smoothstep(.236,.648,n.y+rock.r*.37-.087*rift);
 float firn=altitude+24.*strata-13.*rift+9.*shelf+44.*(stone.g-.156);
 float snow=smoothstep(67.,121.,firn)*smoothstep(.244,.721,n.y+stone.r*.713+.08);
 snow=max(snow,smoothstep(124.,154.,firn)*.918);
 float forest=(1.-smoothstep(27.,56.,altitude+6.*strata+8.*rift))*scree;
 vec2 relief=texture(faults,face*.684).rg*2.-1.;
 vec2 cracks=texture(faults,fold*vec2(.11,.29)).rg*2.-1.;
 vec3 across=normalize(cross(n,abs(n.y)>.929?vec3(1.,.0,.0):vec3(.0,1.,.0)));
 vec3 along=cross(across,n);
 vec2 scar=relief*.679+cracks*.361;
 vec3 rock_face=normalize(n+(scar.x*across+scar.y*along)*(1.31-.85*forest));
 float sunlit=max(dot(rock_face,toward_sun),.0);
 float blade=smoothstep(.618,1.38,shelf+.7*strata+.56*stone.r);
 vec3 leaf=mix(vec3(.014,.038,.032),vec3(.071,.118,.037),clean);
 leaf=mix(leaf,vec3(.367,.247,.061),blade);
 vec3 earth=mix(face_color,leaf*(.403+3.8*rock.g+1.1*detail.g),forest);
 earth*=1.-.26*wet;
 vec3 glacier=vec3(.732,.848,.927)*(.391+.37*scree+.63*stone.r+.67*detail.r);
 vec3 albedo=mix(earth,glacier,snow);
 float ground=clamp(UV2.x,.0,1.);
 albedo=mix(albedo,vec3(.013,.038,.023)*(.27+rock.g*2.11),smoothstep(.018,.86,ground)*.913);
 albedo*=.917+.15*scree-.19*length(scar)-.228*ground;
 vec3 amber=mix(vec3(1.14,1.066,.929),vec3(1.41,.746,.408),low);
 vec3 diffuse=albedo*amber*(.091+1.147*sunlit)*ray*access.y*sky;
 vec3 fill=mix(vec3(.231,.359,.581),vec3(.326,.419,.477),cloud);
 vec3 shade=albedo*fill*(.287+.637*sky);
 vec3 day=diffuse+shade;
 float rim=smoothstep(.0,.83,dot(rock_face,normalize(vec3(-.23,.31,-.88))));
 vec3 star=albedo*vec3(.025,.066,.164)*(.254+.463*sky+.641*rim*ray)+vec3(.008,.011,.019);
 vec3 color=mix(star,day,sun);
 // The deepest glens are filled with cold air. Break the bank of mist
 // along the prevailing wind, using world space so the view can turn.
 vec2 uv=pos.xz*.0041+pos.y*.00068;
 vec2 move=TIME*vec2(.0025,-.00092);
 float eddies=texture(schist,uv+move).r+texture(vein,uv*.633-move*.59).g;
 float veil=1.-smoothstep(2.,19.,abs(altitude-24.+(eddies-.29)*56.+7.*strata));
 float height=1.-smoothstep(61.,153.,altitude);
 float distant=1.-exp(-depth*(.00109+.0027*veils+.0014*cloud));
 float haze=clamp(distant*(.217+.212*height)+veil*(.179+.49*veils)*smoothstep(90.,224.,depth),.0,.948);
 vec3 air=mix(vec3(.384,.557,.771),vec3(.302,.39,.45),cloud);
 air=mix(air,vec3(.674,.441,.343),low*.84);
 air=mix(vec3(.013,.034,.079),air,sun);
 vec3 mist=air*(.746+.28*reach+.27*veil);
 ALBEDO=mix(color,mist,haze);
}
