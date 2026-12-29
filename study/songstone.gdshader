shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D limestone : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D charred : filter_linear_mipmap,repeat_enable;
uniform sampler2D rasp : hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D bloom : filter_linear_mipmap,repeat_enable;

#include "res://underlight.gdshaderinc"
uniform float day=.5;
varying vec3 at;

void vertex(){
 exposed=CUSTOM0;
 at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

// Blend near the turning edge of each shaft. A single projection
// sends the grain into long streaks on rolls and hollow mouldings.
vec3 skin(vec3 p,vec3 blend){
 return texture(limestone,p.zy).rgb*blend.x+
        texture(limestone,p.xz).rgb*blend.y+
        texture(limestone,p.xy).rgb*blend.z;
}

void fragment(){
 vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
 float mark=UV2.y;
 vec2 grain=at.zy*vec2(.737,.891)+at.xx*vec2(.631,-.539);
 grain.x+=.217*at.y-.089*mark;
 vec3 weights=n*n;
 weights=weights*weights;
 weights/=max(dot(weights,vec3(1.)),.001);
 vec3 spot=at+vec3(.422,-.207,.134)*mark;
 vec3 rock=skin(spot*1.27,weights);
 float grit=skin(spot*4.712+vec3(.43,.01,.31),weights).g;
 vec2 return_cut=vec2(at.x+.53*at.y,at.z*.841-at.y*.42);
 vec2 side_grain=vec2(at.x-.63*at.y,at.z+at.y*.82);
 float veins=texture(bloom,return_cut*1.947).g;
 vec2 pocks=texture(rasp,grain*1.287).rg*2.-1.;
 vec2 fine=texture(rasp,side_grain*6.448).gr*2.-1.;
 float ash=texture(charred,side_grain*1.38).g;
 float pits=texture(charred,return_cut*4.94).r;
 // Lime wash has mostly survived in cuts a cloth cannot reach.
 float old=smoothstep(.246,.613,.48*veins+.37*ash+.22*pits+.51*grit);
 float mottled=clamp(.237+2.068*rock.g+1.17*grit+.267*ash,.293,1.691);
 float warm=smoothstep(.324,.41,mark);
 vec3 tone=mix(vec3(.126,.106,.083),vec3(.319,.277,.217),smoothstep(.066,.327,mark));
 tone=mix(tone,vec3(.302,.212,.123),warm);
 tone=mix(tone,vec3(.136,.117,.102),old*.304);
 tone=(tone+.192*rock)*mottled;
 float grazing=1.-abs(n.x);
 float etch=smoothstep(.16,.38,rock.g+.47*grit-.12*veins);
 tone=mix(tone*.793,tone+vec3(.067,.068,.071),etch);
 float mark_low=1.-smoothstep(.34,.724,at.y);
 tone*=1.-(.13+.228*old)*mark_low-.142*grazing;
 // A shelf of pale dust on the lip, streaks in the lee of the fire.
 float inside=1.-smoothstep(1.207,1.56,abs(at.z));
 float lintel=smoothstep(1.99,2.24,at.y);
 float under=clamp(-n.y,0.,1.);
 float side=max(0.,-sign(at.z)*n.z);
 float smoke=(.46*inside+.28*side+.38*under+.13)*mix(1.,.49,lintel);
 float dust=clamp(n.y,0.,1.)*smoothstep(.13,.65,veins+.3*grit)*.233;
 float stain=smoothstep(.139,.768,smoke*(.824+.42*ash+.284*old));
 tone=mix(tone,vec3(.043,.031,.021)*(.412+.973*pits+.39*old),.765*stain);
 tone=mix(tone,vec3(.247,.219,.184),dust);
 float alloy=smoothstep(.45,.549,mark);
 float gem=smoothstep(.84,.914,mark);
 vec3 brass=mix(vec3(.34,.155,.047),vec3(.625,.322,.082),smoothstep(.61,.672,mark));
 brass=mix(brass,vec3(.054,.091,.079),old*.659+.138*pits);
 tone=mix(tone,brass*mottled,alloy);
 tone=mix(tone,vec3(.009,.183,.137)*(.433+3.56*rock.g),gem);
 ALBEDO=tone*UV2.x;
 AO=.86;
 if(exposed.w>.086 && exposed.w<.921){
  ALBEDO*=relief_light(exposed,day);
  AO=1.-clamp(exposed.g*.72+exposed.r*.33,.0,.85);
  AO_LIGHT_AFFECT=.14;
 }
 METALLIC=alloy*(.885-.273*old-.326*gem);
 ROUGHNESS=clamp(.78-.43*alloy-.16*gem+.137*old+.08*fine.g+.136*stain,.185,.989);
 vec3 noise=vec3(.178*pocks.x+.183*fine.y,.199*pocks.y+.176*fine.x,.215*pocks.x-.193*fine.y);
 noise*=1.41-.581*etch;
 NORMAL=mat3(VIEW_MATRIX)*normalize(n+noise*(1.-.71*alloy));
}
