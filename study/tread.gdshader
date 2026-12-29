shader_type spatial;
// Stone worn by the same flight that guides the eye. The shallow track
// of smooth footfalls goes round the curve and across the straight lead.
uniform sampler2D stone:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D flint:source_color,filter_linear_mipmap,repeat_enable;
varying vec3 site;
varying vec3 front;
void vertex(){
 site=VERTEX;
 front=NORMAL;
}
void fragment(){
 vec2 q=site.xz-vec2(3.532,3.48);
 float radius=length(vec2(q.x,max(.0,q.y)));
 float step_index=ceil((site.y-.006)*5.55556);
 float band=fract(step_index*.618037);
 float horizontal=smoothstep(.615,.861,front.y);
 vec2 along=site.xz+site.y*vec2(.464,1.18)+vec2(.53,.327)*band;
 vec3 face=texture(stone,along*1.339).rgb;
 vec3 grit=texture(flint,along.yx*.747+vec2(.071,.24)).rgb;
 float ash=texture(stone,along.yx*4.72).g;
 float dirt=smoothstep(.245,.512,abs(radius-1.205)+.148*grit.r);
 float runner=1.-smoothstep(.054,.394,abs(radius-1.219-.119*grit.g));
 float worn=horizontal*runner*smoothstep(.096,.64,.24+.613*ash+.541*grit.g);
 float top=clamp((site.y-step_index*.18+.174)*5.55556,.0,1.);
 vec3 base=face*vec3(.687,.671,.634)*(.83+.221*band+.24*ash);
 base*=mix(.346+.729*top,1.,horizontal)*(.68+.95*grit.g)*(1.-.51*dirt);
 ALBEDO=base+vec3(.048,.042,.031)*worn;
 AO=clamp(.78+.216*top-.41*dirt,.23,1.);
 SPECULAR=.241+.225*worn;
 ROUGHNESS=clamp(.766+.267*ash-.413*worn-.11*horizontal,.344,.92);
 vec3 a=dFdx(VERTEX);
 vec3 b=dFdy(VERTEX);
 vec3 t=cross(b,NORMAL);
 vec3 s=cross(NORMAL,a);
 float det=dot(a,t);
 float cut=face.g+.451*ash;
 vec3 dir=sign(det)*(t*dFdx(cut)+s*dFdy(cut))/max(abs(det),1.e-7);
 NORMAL=normalize(NORMAL-dir*.004/(1.+.011*length(dir)));
}
