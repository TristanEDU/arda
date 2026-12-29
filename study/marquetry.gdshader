shader_type spatial;
render_mode cull_disabled;

uniform sampler2D marquetry:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D scratches:hint_normal,filter_linear_mipmap,repeat_enable;
uniform float selected=0.;
uniform float pressed=0.;
uniform float daylight=.5;
varying vec3 place;
varying vec4 surface;

void vertex(){
 surface=COLOR;
 place=VERTEX;
}
float relief(vec2 at){
 return dot(texture(marquetry,at).rgb,vec3(.38,.53,.09));
}
void fragment(){
 vec3 rgb=texture(marquetry,UV).rgb;
 float gilding=smoothstep(.104,.4,relief(UV));
 float rim=surface.r;
 float bronze=surface.g;
 float has_stone=surface.b;
 float key=floor(surface.a*4.+.5);
 float hover=key>0. && abs(key-selected)<.31?1.:0.;
 float click=key>0. && abs(key-pressed)<.31?1.:0.;
 vec2 direction=UV2*2.-1.;
 vec2 dx=vec2(.00136,0.);
 vec2 dy=vec2(0.,.00202);
 vec2 grain=vec2(relief(UV-dx)-relief(UV+dx),relief(UV+dy)-relief(UV-dy));
 grain=mat2(direction,vec2(-direction.y,direction.x))*grain;
 vec2 patina=texture(scratches,place.xy*6.1+vec2(.02,.13)).xy*2.-1.;
 vec3 n=normalize(NORMAL+vec3(grain*.73+patina*.13,0.)*(1.-has_stone));
 NORMAL=n;
 vec3 fill=mix(vec3(.331,.21,.116),vec3(.363,.319,.259),daylight);
 float flicker=.018*sin(TIME*3.26+place.x)+.012*sin(TIME*7.04);
 float brass=max(bronze,gilding*.87);
 vec3 timber=rgb*(.78+rim*.44);
 vec3 alloy=mix(vec3(.155,.068,.021),vec3(.711,.408,.133),clamp(rim*.8+rgb.r*.91,0.,1.));
 vec3 skin=mix(timber,alloy,bronze);
 vec3 jade=mix(vec3(.011,.034,.037),vec3(.053,.297,.23),.66+.32*sin(8.*n.x+n.y*5.+patina.x));
 skin=mix(skin,jade,has_stone);
 float glint=pow(max(0.,dot(reflect(-VIEW,n),normalize(vec3(-.48,.55,.76)))),14.);
 float bounce=pow(max(0.,dot(reflect(-VIEW,n),normalize(vec3(.91,.07,.64)))),18.);
 float bright=(.38+gilding*.26)*brass;
 float bevel=.56+.44*max(0.,dot(n,normalize(vec3(-.51,.47,.79))));
 vec3 light=vec3(.99,.72,.39)*(.29*glint+.217*bounce)*(.13+.91*brass+.865*has_stone);
 float lower=1.-smoothstep(-.81,-.29,place.y);
 fill+=vec3(.66,.36,.19)*(.024+lower*.18+flicker*lower);
 // Confine the reflected light to the tooled leather and the gold leaf.
 vec2 capsule=abs((UV-vec2(.5,.625))*vec2(5.2,4.06))-vec2(1.84,.08);
 float inset=1.-smoothstep(.27,.36,length(max(capsule,vec2(0.))));
 float gleam=hover*(.215+.039*sin(TIME*4.8));
 ALBEDO=skin*bevel;
 METALLIC=mix(.028,.58,brass);
 ROUGHNESS=.52-brass*.208+patina.x*.15-has_stone*.18;
 SPECULAR=.43+brass*.217;
 EMISSION=(skin*(fill+bright*vec3(.71,.61,.49))*bevel+light)*(1.-click*.25)
        + (vec3(.086,.234,.183)*inset+vec3(.88,.631,.317)*gilding)*gleam*(1.-click*.55)
        + vec3(.077,.176,.158)*has_stone*max(0.,n.y);
}
