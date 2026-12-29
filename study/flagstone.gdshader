shader_type spatial;
uniform sampler2D inclusions:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D flags:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D pits:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D carbon:filter_linear_mipmap,repeat_enable;
uniform sampler2D damage:filter_linear_mipmap,repeat_enable;
#include "res://rest.gdshaderinc"
#include "res://passage.gdshaderinc"
uniform float storm=0.;
uniform float sky=1.;
uniform float evening=.0;

// Reflected light from the arched openings. Integrate over a soft
// footprint that widens with the path to the opening and slab roughness.
float window(vec2 p,vec3 ray,float rough){
 if(ray.z>-.037||ray.y<-.16||p.y< -5.35)return .0;
 float path=(p.y+5.35)/-ray.z;
 vec2 hit=vec2(p.x,.0025)+ray.xy*path;
 float u=min(abs(hit.x),abs(abs(hit.x)-2.62));
 float r=.026+rough*(.061+.147*path);
 float high=3.16+2.21*sqrt(max(.0,1.-u/1.31));
 float low=.31+.53*smoothstep(1.05,1.56,abs(hit.x));
 float vertical=smoothstep(low-r,low+r,hit.y)*(1.-smoothstep(high-r,high+r,hit.y));
 float width=1.-smoothstep(1.176-r,1.176+r,u);
 return vertical*width*(1.-smoothstep(6.9,13.,path));
}
varying vec2 metres;
void vertex(){
 metres=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment(){
 vec2 p=metres;
 vec2 course=mat2(vec2(.967,.255),vec2(-.255,.967))*UV;
 vec3 lime=texture(inclusions,course*2.117+.481*UV.yx).rgb;
 vec3 slab=texture(flags,UV*1.46).rgb;
 vec3 grain=texture(flags,UV.yx*4.83-.61*p).rgb;
 vec3 grease=texture(damage,p*.209).rgb;
 float dust=texture(damage,p.yx*.883+.147*UV).r;
 float ash=texture(carbon,UV*.487+.16*p).g;
 vec2 carving=texture(pits,UV*1.279).rg*2.-1.;
 vec2 chips=texture(pits,UV.yx*4.24).rg*2.-1.;
 float intact=COLOR.g;
 float mineral=clamp(.28+.49*grain.g+.36*dust-.18*COLOR.b,.04,.99);
 float ao=.217+.783*intact;
 float traffic=(1.-smoothstep(.07,.819,abs(abs(p.x)-2.44+.482*grease.g)))*
               (1.-smoothstep(2.68,4.91,abs(p.y)));
 // Wind-blown rain reaches across the threshold only below the open arches.
 float outside=(1.-smoothstep(-5.63,-4.03,p.y+grease.r*.61-.214*dust))*(1.-smoothstep(2.71,3.3,abs(p.x)));
 float damp=clamp((storm*.92+.071)*outside*(.79+.51*grease.b),0.,1.);
 float hearth=1.-smoothstep(.0,1.18,length(vec2((p.x+3.71)*.931,p.y*.411)));
 float hearth_side=1.-smoothstep(.05,1.443,length(vec2((p.x+3.21)*.896,p.y*.447)));
 float stair=1.-smoothstep(.187,1.475,length(vec2((p.x-3.034)*1.14,p.y-2.993)));
 float gate=1.-smoothstep(.174,1.271,length(vec2((p.x-2.866)*2.19,p.y-2.303)));
 float near_legs=max(hearth_side,stair);
 // Every slab has a lighter rubbed path. Its face retains a pitted
 // edge where people turn towards the stool, kitchen irons and stair.
 float weathered=clamp(.314+.43*near_legs+.241*COLOR.b+.213*(.3-dust)-.116*traffic,.13,.99);
 vec3 fossil=lime*vec3(1.778,2.042,2.304);
 float pit=smoothstep(.08,.318,lime.g);
 float worn=clamp(.361+1.33*grease.r-.668*dust-.301*COLOR.b,.02,1.);
 slab=mix(slab,fossil*(.784+.374*worn),weathered);
 vec4 touch=weight_at(p/11.+.5);
 float ember=1.-smoothstep(.02,3.387,length(vec2(p.x+4.683,p.y*.83)));
 float soft=touch.g;
 float tight=touch.r;
 float direct=touch.b*sky*(1.-storm*.58);
 float rimlight=ember*touch.a;
 float foot=clamp(.844*tight+.637*soft,.0,.892);
 float silt=clamp((soft-tight*.93)*(.12+.89*grease.g+.71*ash),.0,.47);
 float contact=has_rest?.0:1.-smoothstep(.0,.113,length(max(abs(p-vec2(.0,.36))-vec2(2.541,4.121),vec2(0.))));
 // Fine grit is swept into the seams and the dark patch by the rake.
 vec3 stain=mix(vec3(.539,.617,.719),vec3(1.123,1.114,1.138),grease.g);
 float scale=(.144+.236*COLOR.r)*(.777+.427*grain.g+.21*dust);
 vec3 base=slab*scale*stain;
 base*=1.+.45*(dust-.33)+.29*(grease.r-.43);
 base=mix(base,base*.36+vec3(.023,.018,.014)*ash,1.-intact);
 // Flecked lime remains in the recessed parts of the flags even
 // after the traffic has polished the tallest grains. Use a second
 // physical scale so these abrasions do not repeat the running bond.
 vec3 powdered=texture(inclusions,.593*p.yx+course*.892+vec2(.411,-.317)).rgb;
 float stain_edge=clamp(.44+.492*grease.r+.381*ash-.407*dust,.171,.97);
 float pock=1.-smoothstep(.057,.123,lime.g*.79+powdered.r*.21);
 float strike=smoothstep(.162,.291,lime.g*.47+powdered.g*.53);
 base*=.853+.877*min(.41,grain.g)*(.569+stain_edge)-.29*pock;
 float loose=hearth*clamp(.196+.83*grease.g+.397*min(1.,ash*2.43),.0,.922);
 float rush=clamp(1.83*grease.g+.437*ash+.264*dust,.0,1.);
 loose=clamp(loose+hearth_side*(.15+.25*rush)+stair*(.063+.164*rush),.0,.77);
 base=mix(base,vec3(.019,.016,.014)*(.627+.89*ash),loose);
 vec2 toolmark=vec2((p.x+3.375)*1.237,p.y+1.43);
 float rake=1.-smoothstep(.071,.436,length(toolmark)+.24*dust-.14*grease.g);
 float heel=1.-smoothstep(.039,.461,length(vec2((p.x+3.42)*1.117,p.y-.383+.093*dust)));
 float drift=clamp((.32*rake+.31*heel+.21*hearth)*(.36+2.27*ash+.326*grease.g),0.,.59);
 // The broom leaves pale streaks in scallops around the raised
 // hearth, with cold powder toward the ash shovel. A scatter of
 // limestone pits and exposed flecks continues under the stair.
 float arc=length(vec2(p.x+2.672,(p.y+.327)*.657))+.019*dust;
 float sweep=.5+.5*sin(arc*66.+grease.g*4.+p.y*3.19);
 float dry=clamp(.78*loose+.216*near_legs+.34*heel,.0,1.);
 float trace=smoothstep(.084,.197,.61*powdered.g+.32*lime.g+.088*ash-.027*dust);
 float fines=clamp(.116+.416*trace+.813*strike-.184*pock,.01,.93)*dry;
 float gather=(1.-smoothstep(.0,.217,abs(p.x+3.408)+.044*dust))*(1.-smoothstep(.849,1.346,abs(p.y)));
 base*=1.-.84*drift-damp*.36;
 base=mix(base,vec3(.126,.117,.111)*(.49+.61*ash+.183*sweep),fines*(.306+.69*gather));
 base+=vec3(.096,.086,.081)*(1.-.83*traffic)*(.44+.39*dry)*strike;
 base*=.887+.519*powdered.g+.156*pit-.16*pock;
 base*=vec3(.969,.958,.963)+weathered*(pit-.429)*.182;
 base+=vec3(.036,.031,.026)*worn*gate*(.26+.94*grease.r);
 float rub=max(traffic,.84*gate)*(.59+.46*grease.r);
 // Cold daylight reaches across the treads. Loose dust builds up in
 // the still strip outside a contact, where feet seldom move it.
 base=mix(base,vec3(.059,.043,.031)*(.27+.59*dust+.38*ash),silt);
 base*=1.-vec3(.19,.259,.34)*direct;
 base*=1.-vec3(.47,.36,.28)*rimlight;
 base*=1.-.21*contact;
 vec4 traces=residue(p);
 float soot=traces.r;
 float dragged=traces.g*intact;
 float powder=traces.b;
 float spill=traces.a;
 base*=1.-vec3(.312,.40,.496)*spill;
 base=mix(base,vec3(.034,.023,.016)*(.49+.71*ash),soot*.761);
 base=mix(base,vec3(.26,.23,.196)*(.734+.35*pit),powder*.739);
 base=mix(base,vec3(.291,.262,.213)*(.817+.453*stain_edge),dragged*.635);
 ALBEDO=base*(1.-.79*foot);
 AO=clamp(ao*(1.-.13*contact-.68*foot),.16,1.);
 ROUGHNESS=clamp(.471+mineral*.28+.148*dust-.218*rub+.118*foot+.132*silt-.391*damp+.114*loose-.32*dragged+.141*powder+.097*soot-.16*spill,.253,.983);
 SPECULAR=.336+.17*damp;
 vec2 contour=carving*.349+chips.yx*.21;
 vec3 n=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(contour.x,.0,-contour.y));
 // The limestone flecks are pits and small inclusions in the polished face.
 vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
 vec3 tx=cross(dy,n),ty=cross(n,dx);
 float det=dot(dx,tx);
 float cut=slab.g+.31*grain.g+.647*lime.g+.113*pit+.288*powdered.g-.085*pock-.221*dragged+.136*soot;
 vec3 bump=sign(det)*(tx*dFdx(cut)+ty*dFdy(cut))/max(.0000001,abs(det));
 NORMAL=normalize(n-bump*.00482/(1.+.009*length(bump)));
 vec3 eye=normalize(CAMERA_POSITION_WORLD-vec3(p.x,.0025,p.y));
 vec3 plane=normalize(mix(vec3(.0,1.,.0),mat3(INV_VIEW_MATRIX)*NORMAL,.163+.475*(1.-intact)));
 vec3 ray=reflect(-eye,plane);
 float coat=clamp((1.08-ROUGHNESS)*1.83+.25*rub,.0,1.);
 float view=.125+.875*pow(1.-clamp(dot(plane,eye),.0,1.),3.);
 float sunlit=window(p,ray,ROUGHNESS)*(1.-.81*touch.b)*(1.-.83*foot);
 vec3 light=mix(vec3(.71,.917,1.07),vec3(1.,.624,.325),evening);
 EMISSION=light*sunlit*view*coat*coat*ao*(.136+.166*damp)*(.085+.915*sky);
}
