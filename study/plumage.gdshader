shader_type spatial;
render_mode cull_disabled;
// Feather vanes take their colour from the two webs of the shaft.
// A small view-dependent lobe catches light in the blue mantle.
void fragment(){
 if(dot(NORMAL,VIEW)<.0)NORMAL=-NORMAL;
 vec3 paint=COLOR.rgb;
 float type=COLOR.a;
 float light=max(0.,dot(NORMAL,VIEW));
 float gloss=0.;
 float plume=1.-step(.32,type);
 if(type<.15){
  float rib=abs(UV.x);
  float v=UV.y*35.+rib*3.181+.44*sin(UV.y*17.);
  float w=clamp(1.-fwidth(v)*1.12,.0,1.);
  float filament=sin(v*6.283);
  float line=(1.-smoothstep(.011,.066,rib))*(1.-smoothstep(.466,.924,UV.y));
  paint=paint*(1.+(.059*filament-.051*abs(filament))*w-.116*rib*rib)+vec3(.063)*line;
 }else if(type<.32){
  float v=UV.x*21.+.497*sin(UV.y*19.+UV.x);
  paint*=1.-.038*sin(v*6.283)*clamp(1.-fwidth(v),0.,1.);
 }
 vec3 c=pow(max(paint,vec3(.0)),vec3(2.17));
 float blue=smoothstep(.04,.28,paint.b-paint.r)*plume;
 c*=mix(vec3(1.),vec3(.831,.941+.382*light,1.125-.327*light),blue);
 if(type>.65)gloss=1.;
 ALBEDO=c;
 BACKLIGHT=c*plume*.116;
 RIM=.186*plume;
 RIM_TINT=.74;
 ROUGHNESS=type>.65?.179:(type>.5?.426:(.782-.273*blue));
 SPECULAR=.264+.17*blue+.395*gloss;
 if(type>.866)EMISSION=c*.581;
}
