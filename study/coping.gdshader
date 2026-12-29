shader_type spatial;
render_mode cull_disabled;
uniform sampler2D limestone:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform float storm=0.;
uniform float drops=0.;
varying vec3 position;
float hash(vec2 p){
 vec3 r=fract(p.xyx*vec3(.13351,.128763,.8491));
 r+=dot(r,r.yzx+31.76);
 return fract(r.x*(r.y+r.z));
}
float drop(vec2 p){
 vec2 cell=floor(p);
 vec2 rel=fract(p)-vec2(.5);
 float phase=hash(cell);
 rel+=vec2(phase-.5,hash(cell.yx+1.)-.5)*.371;
 float t=fract(phase+TIME*(.77+.315*phase));
 float radius=length(rel);
 return sin(76.*(radius-t*.389))*smoothstep(.0,.042,t)*(1.-smoothstep(.08,.88,t))*(1.-smoothstep(.0,.128,abs(radius-t*.32)));
}
void vertex(){position=VERTEX;}
void fragment(){
 vec3 face=texture(limestone,UV).rgb;
 float chip=dot(face,vec3(.239,.602,.159));
 float dark=1.-smoothstep(.03,.29,chip);
 float open=COLOR.b;
 float grain=smoothstep(.32,.84,chip);
 float slick=clamp(open*storm*(1.-.32*grain),.0,.96);
 float pressure=chip;
 if(drops>.012)pressure+=.091*drop(position.xz*14.32)*drops*open;
 vec2 gradient=vec2(dFdx(pressure),dFdy(pressure));
 float distant=1.-smoothstep(.566,3.,length(VERTEX));
 float gold=step(.225,COLOR.g)*smoothstep(1.94,3.19,face.r/max(.01,face.b))*smoothstep(.084,.513,face.r);
 NORMAL=normalize(NORMAL-vec3(gradient.x,-gradient.y,0.)*(.296+.77*distant));
 ALBEDO=face*vec3(.77,.821,.842)*COLOR.r*(1.-.38*slick);
 METALLIC=gold*.792;
 ROUGHNESS=mix(.764+.168*dark-.29*gold,.222+.114*dark,slick);
 SPECULAR=.28+.27*slick;
 AO=.837+.163*grain;
}
