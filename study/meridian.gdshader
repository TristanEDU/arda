shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
// North on the rose faces the three windows. The four little inlaid
// lines continue its axes across the parquet, here level with the steps.
uniform sampler2D boards : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rose : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D pores : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D scratches : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D tide : source_color,filter_linear_mipmap,repeat_enable;
varying vec3 position;
void vertex(){
 position=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float line(float x,float radius,float width){
 float aa=max(.00034,.64*fwidth(x));
 return 1.-smoothstep(width-aa,width+aa,abs(x-radius));
}
void fragment(){
 vec2 deck=position.xz;
 vec2 q=deck-vec2(3.602,1.126);
 float radius=length(q);
 vec2 v=q/.692;
 // The shell star is just north of the centre of the original veneer.
 vec2 uv=vec2(.4986,.4806)+v*vec2(.486,mix(.469,.494,step(0.,v.y)));
 float grain=texture(tide,.282*deck+.007).r;
 float scuff=texture(scratches,deck*.71).r;
 float nick=texture(tide,deck*1.08+.274).g;
 float route=abs(deck.x-3.747-.485*smoothstep(1.617,2.763,deck.y)-.503*smoothstep(2.32,3.404,deck.y));
 float worn=(1.-smoothstep(.03,.526,route))*(.485+1.061*scuff+1.19*nick);
 float turn=1.-smoothstep(.251,.479,length(q-vec2(.272,-.026))+.111*grain);
 worn=clamp(worn+.326*turn,.0,1.);
 vec2 floor_uv=vec2(deck.x,-deck.y)*.353;
 vec3 base=texture(boards,floor_uv).rgb*vec3(.368,.258,.193);
 vec3 slice=texture(rose,uv).rgb;
 vec2 tooth=texture(pores,floor_uv).rg*2.-1.;
 vec2 left=min(deck-vec2(2.798,-.091),vec2(5.176,3.251)-deck);
 float inset=min(left.x,left.y);
 float border=1.-smoothstep(.017,.019,inset);
 float plan=smoothstep(.82,.985,(mat3(INV_VIEW_MATRIX)*NORMAL).y);
 float medallion=(1.-smoothstep(.690,.694,radius))*plan;
 float ebony=(1.-smoothstep(.714,.716,radius))*plan;
 float edge=max(line(inset,.0,.004),line(inset,.013,.0015));
 float stringing=max(max(line(radius,.689,.0035),line(radius,.708,.0025)),edge);
 float axis=max(line(q.x,.0,.0021),line(q.y,.0,.0021))*(1.-ebony)*step(.021,inset);
 float collar=line(radius,.725,.0029);
 float strip=clamp(max(axis,max(stringing,collar)),.0,1.)*plan;
 float bright=dot(slice,vec3(.38,.49,.13));
 float brass=smoothstep(.32,.56,bright)*medallion;
 float metal=max(strip,(1.-.91*scuff)*brass*.44);
 float joint=max(line(radius,.716,.002),line(inset,.02,.0021));
 vec3 darker=vec3(.058,.029,.016)*(.741+2.317*grain);
 vec3 timber=mix(base,darker,max(border,ebony));
 timber=mix(timber,slice*vec3(.806,.807,.838),medallion);
 timber=mix(timber,vec3(.553,.311,.099)*(.688+.93*scuff),strip);
 float stain=clamp(.552+1.146*grain+.67*nick+.559*scuff,.512,1.37);
 vec3 colour=timber*stain;
 colour=mix(colour,vec3(.205,.113,.065)*(1.121+.54*grain),.247*worn);
 float edge_dust=1.-smoothstep(-.106,.18,inset);
 ALBEDO=(colour+.011*vec3(1.2,1.,.685)*edge_dust*grain)*(1.-.446*joint);
 METALLIC=metal;
 ROUGHNESS=clamp(.786-.263*worn-.178*metal-.048*medallion+.067*nick+.077*edge_dust,.294,.944);
 SPECULAR=.369;
 vec3 bump=vec3(tooth.x,.0,-tooth.y)*(.48-.401*medallion);
 vec3 n=normalize(NORMAL+mat3(VIEW_MATRIX)*bump*plan*(1.-.42*worn));
 // Dull open seams, waxed veneer, pearl and a very slightly raised wire.
 float h=.00058*bright*medallion+.00084*strip-.0018*joint+.00061*nick;
 vec3 dx=dFdx(VERTEX);
 vec3 dy=dFdy(VERTEX);
 vec3 a=cross(dy,n);
 vec3 b=cross(n,dx);
 float area=dot(dx,a);
 vec3 slope=(a*dFdx(h)+b*dFdy(h))*sign(area)/max(abs(area),1.e-9);
 NORMAL=normalize(n-slope/(1.+1.57*length(slope)));
}
