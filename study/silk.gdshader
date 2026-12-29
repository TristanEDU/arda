shader_type spatial;
render_mode cull_disabled;
// Across the warp in UV.x, length down the loom in metres in UV.y.
// Narrow gold thread turns twice around a diamond in the centre.
void fragment(){
 float w=abs(UV.x-.5)*2.;
 float turn=UV.y*41.;
 float density=1.-smoothstep(.28,.9,fwidth(turn));
 float strand=1.-smoothstep(.3,.72,fwidth(turn)*6.);
 float band=abs(fract(turn)-.5)*2.;
 float daub=1.-smoothstep(.03,.163,abs(w*.92-band*.583));
 float fillet=1.-smoothstep(.03,.126,abs(w-.795));
 float gilding=max(fillet,(.67*daub+.142*(1.-smoothstep(.079,.162,abs(w-.533))))*density);
 float weave=.5+.5*cos(6.283*(turn*6.+w*7.));
 float warp=.5+.5*sin(6.283*17.*w+.3*weave);
 vec3 silk=pow(COLOR.rgb,vec3(2.05))*(1.04+.47*strand*(weave-.33)+.21*strand*warp);
 vec3 gold=vec3(.824,.425,.094)*(.94+.42*warp*strand);
 ALBEDO=mix(silk,gold,.92*gilding)*(1.-.321*smoothstep(.924,1.,w));
 ROUGHNESS=.759-.397*gilding+.104*strand*weave;
 SPECULAR=.273+.325*gilding;
 METALLIC=.76*gilding;
 RIM=.086;
 RIM_TINT=.59;
}
