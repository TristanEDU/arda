shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D body:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D pores:hint_normal,filter_linear_mipmap,repeat_enable;
uniform float draught=.3;
uniform float day=.5;
#include "res://underlight.gdshaderinc"
varying vec3 clay;
varying vec3 location;
void vertex(){
 exposed=CUSTOM0;
 clay=VERTEX;
 location=(MODEL_MATRIX*vec4(clay,1.)).xyz;
 // Share the displacement even at the joint between pinna and stem.
 float loose=UV2.y>9.?1.-smoothstep(1.16,1.94,clay.y):smoothstep(.42,1.13,clay.y);
 float high=(.53+draught)*loose;
 float curl=.75*sin(1.42*TIME+clay.z*3.4)+.25*sin(2.91*TIME+.74+clay.x*5.);
 VERTEX.x+=high*curl*.006;
 VERTEX.z+=high*.0036*sin(1.673*TIME+clay.x*1.46);
}
float line(float d,float w){
 float edge=clamp(.64*fwidth(d),.00032,.013);
 return 1.-smoothstep(max(0.,w-edge),w+edge,abs(d));
}
void fragment(){
 if(dot(NORMAL,VIEW)<.0)NORMAL=-NORMAL;
 vec3 p=clay;
 vec2 site=p.xz*.925+p.y*vec2(-.493,.854);
 vec3 blot=texture(grain,site*1.68).rgb;
 vec3 grit=texture(body,site*3.62).rgb;
 float pit=texture(body,site*14.22).r;
 vec2 furrows=texture(pores,site*4.116).rg*2.-1.;
 float patina=clamp(dot(blot,vec3(.923,1.38,.616)),.0,1.);
 float wear=clamp(.17+grit.r*.84+pit*.73,.0,1.);
 float pot=UV2.y;
 float h=p.y;
 float polished=.0;
 float metal=.0;
 float rough=.774;
 float height=.00015*pit;
 vec3 c=vec3(.0);
 vec3 back=vec3(.0);
 if(pot>9.){
  // Cloth ties have kept their ochre dye. A few straw-coloured stalks
  // are left on the pegs between the summer and autumn cuttings.
  float vein=1.-smoothstep(.03,.112,abs(UV.y));
  float mottled=clamp(.36*wear+.81*patina+.089*pit+.143*UV.x,.0,1.);
  c=mix(vec3(.092,.058,.012),vec3(.436,.312,.116),mottled);
  if(pot>10.5 && pot<11.5){
   c=mix(vec3(.041,.043,.009),vec3(.248,.271,.076),mottled);
   c=mix(c,vec3(.27,.116,.023),smoothstep(.86,.975,UV.x+.128*wear));
   c*=.77+.22*wear+.24*vein;
   back=.48*c;
   height+=vein*.000317;
  }else if(pot>11.5 && pot<14.5){
   vec3 top=pot<12.5?vec3(.824,.571,.313):(pot<13.5?vec3(.465,.248,.407):vec3(.833,.396,.044));
   c=top*(.348+.773*mottled)*(.685+UV.x*.46);
   height+=.00041*pit;
   back=.43*c;
  }else if(pot>14.5){
   c=mix(vec3(.236,.096,.038),vec3(.846,.625,.245),mottled);
   c*=.81+.166*sin(83.*UV.x+31.*UV.y);
  }
  rough=.716+.156*patina;
 }else if(pot<.5 || pot>7.5){
  float a=atan(p.z,p.x);
  // Old finger grooves, drips collecting in the flutes and small
  // flecks of burnt iron below the glaze.
  float groove=.5+.5*cos(813.*h+4.*patina+1.13*sin(a*4.)+.27*cos(a*21.));
  float pools=clamp(.168+.88*patina+.46*grit.g+.052*cos(23.*a+12.*h),.0,1.);
  float runs=.5+.41*sin(a*23.+sin(5.*h)+4.*patina)+.09*sin(a*61.);
  float glass=smoothstep(.102,.114,h+runs*.027+.006*patina)*float(pot<.5);
  float chip=smoothstep(.417,.426,h+.004*wear-.002*groove);
  glass*=1.-chip*.88;
  vec3 fired=mix(vec3(.27,.088,.036),vec3(.511,.242,.117),wear);
  vec3 glazecol=mix(vec3(.023,.057,.043),vec3(.144,.303,.254),pools);
  glazecol=mix(glazecol,vec3(.196,.238,.138),smoothstep(.55,1.,pools+.29*runs)*.5);
  c=mix(fired,glazecol,glass)*(.78+.22*wear+.037*groove);
  float y=h-.246+(patina-.29)*.00145;
  float x=abs(fract((a+3.14159)*3.0239439+.108)-.5)*.071;
  float shield=abs(y*.92+.001)+x*1.49;
  float band=line(y-.073,.0018)+line(y+.091,.002)+line(y+.085,.00093);
  float lancet=line(shield-.053,.00169);
  float stem=line(x,.002)*(1.-smoothstep(.029,.034,abs(y)));
  float veins=line(abs(y+.009)-.017+x*1.33,.00177)*(1.-smoothstep(.012,.015,x));
  float slip=clamp(band+lancet+stem+veins,.0,1.)*smoothstep(.16,.356,wear+.064*patina);
  slip*=1.-smoothstep(.23,.238,length(p.xz));
  c=mix(c,vec3(.582,.369,.172)*(.53+.72*wear),slip*.91);
  rough=mix(.771,.372+.192*patina+.119*groove,glass)-.085*slip;
  polished=glass*.88;
  height+=.00023*groove+.00029*patina+.00058*slip;
 }else if(pot<1.5){
  c=mix(vec3(.298,.127,.039),vec3(.839,.628,.312),wear);
  rough=.46;
 }else if(pot<2.5){
  c=mix(vec3(.242,.081,.019),vec3(.894,.467,.147),wear);
  c=mix(c,vec3(.038,.128,.101),smoothstep(.36,.66,patina)*.78);
  metal=.62;
  rough=.32+.21*patina;
 }else if(pot<3.5){
  c=vec3(.011,.005,.003)*(.41+.66*wear);
 }else if(pot<4.5){
  c=mix(vec3(.018,.008,.004),vec3(.124,.065,.022),wear)*(.53+.84*patina);
  rough=h<.05?.23:.884;
  height+=.00068*pit;
 }else{
  float age=smoothstep(6.5,6.8,pot);
  float stem=1.-step(.5,abs(pot-6.));
  float f=UV.x;
  float d=abs(UV.y);
  float spinal=1.-smoothstep(.018,.084,d);
  float pattern=sin((f-.061*d+.003*sin(11.*f))*49.);
  float vein=smoothstep(.739,.981,pattern)*.138;
  float colour=clamp(.128+.47*patina+.32*wear+.237*h+.039*pattern,.0,1.);
  vec3 leaf=mix(vec3(.024,.058,.009),vec3(.212,.354,.063),colour);
  leaf=mix(leaf,vec3(.197,.101,.023),smoothstep(.826,.99,f+patina*.183)*.72);
  leaf=mix(leaf,mix(vec3(.111,.041,.013),vec3(.468,.258,.057),patina*.65+wear*.75),age);
  leaf*=.78+.22*smoothstep(.06,.89,d);
  c=mix(leaf*(1.+vein+spinal*.45),vec3(.129,.188,.045),stem);
  rough=.542+.219*wear;
  if(age>.5)c*=.77+.63*grit.r+.24*pit;
  height+=.00031*spinal+.00012*vein;
  back=c*.47;
 }
 vec3 u=dFdx(VERTEX);
 vec3 v=dFdy(VERTEX);
 vec3 nx=cross(v,NORMAL);
 vec3 ny=cross(NORMAL,u);
 float area=dot(u,nx);
 vec3 slope=sign(area)*(nx*dFdx(height)+ny*dFdy(height))/max(abs(area),1.e-10);
 NORMAL=normalize(NORMAL-slope/(1.+3.6*length(slope))+vec3(furrows*.061,.0));
 ALBEDO=c*UV2.x*(1.+.16*float(pot<4.5));
 if(exposed.w>.086 && exposed.w<.921){
  vec3 lighting=relief_light(exposed,day);
  ALBEDO*=mix(vec3(1.),lighting,pot>4.5?.84:.74);
  back*=lighting;
 }
 ROUGHNESS=clamp(rough,.24,.913);
 METALLIC=metal;
 CLEARCOAT=polished*.55;
 CLEARCOAT_ROUGHNESS=.41;
 SPECULAR=.423;
 // Reflections of the oil lamp and the three actual arches. Use
 // world-space sight lines so a turn changes the highlights. The
 // steep ledge occludes most of the lamp below the cabinet.
 vec3 reflected=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
 vec3 toward=normalize(vec3(4.24,1.409,1.987)-location);
 float glint=pow(max(0.,dot(toward,reflected)),27.);
 float sheen=metal*.58+.12*polished;
 vec3 light=vec3(.84,.413,.154)*glint;
 if(reflected.z<-.05 && sheen>.0){
  float path=(-5.37-location.z)/reflected.z;
  vec2 hit=location.xy+reflected.xy*path;
  float dx=min(abs(hit.x),abs(abs(hit.x)-2.61));
  float width=.47+rough*.069*path;
  float arch=1.-smoothstep(1.16-width,1.16+width,dx);
  arch*=1.-smoothstep(4.934-width,5.186+width,hit.y+.87*dx);
  arch*=smoothstep(.19-width,.61+width,hit.y)*(1.-smoothstep(22.,57.,path));
  light+=arch*vec3(.49,.645,.757)*(.236+.89*day);
 }
 float bounce=(.019+.049*day)*smoothstep(.01,.29,h);
 EMISSION=light*sheen+ALBEDO*(bounce+metal*.109)*vec3(1.,.859,.698);
 BACKLIGHT=back;
}
