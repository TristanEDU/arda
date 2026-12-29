shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx,cull_disabled;

uniform sampler2D linen:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D thread:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grain:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D minerals:filter_linear_mipmap,repeat_enable;
uniform sampler2D scratches:filter_linear_mipmap,repeat_enable;
uniform float day=.5;
#include "res://underlight.gdshaderinc"
#include "res://silver.gdshaderinc"

varying vec3 site;
void vertex(){
 site=VERTEX;
 exposed=CUSTOM0;
}

void fragment(){
 int k=int(UV2.y+.5);
 vec2 board=vec2(dot(site.xz-vec2(2.98,-.53),vec2(.94342,.33160)),
                 dot(site.xz-vec2(2.98,-.53),vec2(-.33160,.94342)));
 vec2 v=vec2(.839*site.x-.54*site.z+.431*site.y,.29*site.x+.753*site.z-.846*site.y);
 vec3 wear=texture(scratches,v*4.31).rgb;
 float fine=texture(minerals,v*6.13).r;
 float spot=texture(minerals,v*1.477+.615*board).g;
 float tooth=texture(thread,v*8.47).r;
 float seed=clamp(4.3*(fine-.586),.0,1.);
 float mottled=clamp(4.7*(spot-.59),.0,1.);
 vec3 tint=vec3(.153,.075,.038);
 float rough=.66;
 float metal=.0;
 float wall=.0;
 float bump=.00019*fine;
 if(k==1 || k==2){
  vec3 flax=k==1?texture(linen,UV).rgb:vec3(.677,.473,.251);
  float nap=texture(thread,UV*vec2(2.1,4.3)).g;
  float stitched=1.-smoothstep(.08,.34,dot(flax,vec3(.36,.55,.09)));
  vec2 mark=board-vec2(.037,-.113);
  float ring=abs(length(mark*vec2(1.,1.042))-.031);
  float tea=(1.-smoothstep(.0001,.0025,ring+(.5-fine)*.001))*(.5+.47*sin(101.*mark.x));
  tint=flax*(.49+.38*nap+.29*fine)*(1.-vec3(.13,.33,.47)*tea);
  bump=.00033*nap+.00034*stitched;
  rough=.962-.173*stitched;
 }else if(k==3){
  vec2 uv=board-vec2(-.008,.051);
  float radius=length(uv);
  vec3 wood=texture(grain,vec2(.5)+uv*vec2(1.2,2.883)).rgb;
  float rings=sin(radius*3316.)*.5+.5;
  float garland=1.-smoothstep(.0003,.00154,abs(radius-.123-.0028*cos(23.*atan(uv.x,uv.y))));
  tint=wood*vec3(1.38,.941,.49)*(.71+.79*spot+.053*rings);
  tint=mix(tint,vec3(.557,.327,.087),garland*.79);
  rough=.462+.16*fine;
  wall=.017;
  bump=.000171*wood.g+.000064*rings+.00043*garland;
 }else if(k==4 || k==14){
  float h=UV.y;
  float a=UV.x*6.2831853;
  float ridge=sin(h*183.+.22*sin(a*4.));
  float clay=clamp(.16*wear.r+.53*mottled+.307*seed+.081*ridge,.0,1.);
  vec3 blue=mix(vec3(.009,.038,.053),vec3(.027,.309,.379),smoothstep(.25,.889,clay));
  float foot=k==14?.0:1.-smoothstep(.07,.086,h-.021*spot);
  float vine=abs(h-.47-.146*sin(9.*a));
  float branch=abs(h-.47-.146*sin(9.*a+1.28));
  float rim=min(abs(h-.215),min(abs(h-.806),abs(h-.922)));
  float gold=k==14?.0:1.-smoothstep(.008,.021,min(min(vine,branch),rim));
  float pearl=k==14?.0:1.-smoothstep(.023,.051,length(vec2(.25*sin(9.*a+.64),h-.47)));
  if(k==4 && dot(board-vec2(.081,-.108),vec2(dot((mat3(INV_VIEW_MATRIX)*NORMAL).xz,vec2(.943,.331)),dot((mat3(INV_VIEW_MATRIX)*NORMAL).xz,vec2(-.331,.943))))<.0){
   gold*=smoothstep(.8,.94,h);
   pearl=.0;
  }
  tint=mix(blue,vec3(.261,.096,.043),foot);
  tint=mix(tint,vec3(.632,.373,.102),gold*(.6+.446*fine));
  tint=mix(tint,vec3(.81,.757,.53),pearl);
  rough=.19+.58*foot+.12*gold+.072*fine;
  metal=gold*.54;
  wall=(1.-foot)*.125;
  bump=.000078*ridge+.00011*fine+.000296*(gold+pearl);
 }else if(k==5 || k==6){
  tint=k==5?vec3(.663,.371,.111):vec3(.462,.503,.538);
  tint*=.73+.44*seed;
  if(k==6){
   float polish=smoothstep(.28,.778,wear.g*1.7+seed*.33);
   tint*=.58+.47*polish+.23*tooth;
  }
  metal=.87;
  rough=.224+.176*wear.g;
  bump=.000087*wear.r;
  wall=.211;
 }else if(k==7){
  vec2 p=board-vec2(.081,-.108);
  float rim=smoothstep(.030,.045,length(p));
  tint=mix(vec3(.063,.014,.0021),vec3(.205,.057,.009),rim);
  rough=.123;
  bump=.0;
  wall=.23;
 }else if(k==8){
  float peel=.5+.31*sin(UV.x*81.+seed*2.1)+.23*sin(UV.x*23.+2.3);
  peel+=.17*sin(159.*UV.x+1.2*mottled);
  tint=mix(vec3(.21,.012,.009),vec3(.618,.167,.027),smoothstep(.21,.94,peel)*spot);
  rough=.274+.18*fine;
  wall=.081;
 }else if(k==9 || k==15){
  float edge=min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y));
  float peel=1.-smoothstep(.008,.018,k==9?edge:1.-UV.x);
  float core=.0;
  float vein=.0;
  if(k==9){
   vec2 c=UV-vec2(.5,.464);
   c+=vec2(.015*(seed-.5),.016*(mottled-.5));
   float a=atan(c.x,c.y);
   float d=length(c*vec2(1.,1.12));
   core=1.-smoothstep(.082,.148,d+.039*cos(5.*a-.14));
   float split=abs(c.x+.004*sin(c.y*33.));
   vein=.39*(1.-smoothstep(.004,.029,split))+
        .37*smoothstep(.79,.99,sin(6.*a+7.*d))*(1.-smoothstep(.0,.29,d));
  }else{
   core=.16+.23*tooth;
   vein=.18*(1.-smoothstep(.0,.15,UV.x));
  }
  vec3 sap=mix(vec3(.52,.314,.121),vec3(.843,.718,.403),.73*seed+.25);
  float rind=1.-smoothstep(.0,.088,k==9?edge:1.-UV.x);
  tint=mix(sap,vec3(.311,.161,.053),min(.84,.43*core+vein+.46*rind));
  tint=mix(tint,vec3(.351,.063,.014),peel);
  bump=.00031*(seed-.31*tooth);
  rough=.453;
  wall=.021;
 }else if(k==10){
  tint=vec3(.073,.026,.011);
  rough=.32;
 }else if(k==11 || k==12){
  float inside=k==12?1.:smoothstep(.286,.823,UV.x+.21*(seed-.5));
  float crumb=texture(minerals,site.xz*14.59+.187*UV).r;
  float brown=k==12?.33:clamp(.44*UV.y+.463*mottled+.351*seed,.0,1.);
  vec3 crust=mix(vec3(.681,.267,.06),vec3(.129,.024,.003),smoothstep(.313,.99,brown));
  float flour=smoothstep(.737,.837,spot*.58+crumb*.42);
  tint=mix(crust,vec3(.884,.56,.223),inside);
  tint=mix(tint,vec3(.75,.636,.443),flour*.44)*(.56+.79*crumb);
  rough=.873-.23*flour;
  bump=.000827*seed+.00216*crumb;
 }else{
  tint=vec3(.061,.049,.008)*(.54+fine);
 }
 vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
 vec3 u=cross(dy,NORMAL),t=cross(NORMAL,dx);
 float area=dot(dx,u);
 vec3 slope=sign(area)*(dFdx(bump)*u+dFdy(bump)*t)/max(.000000002,abs(area));
 NORMAL=normalize(NORMAL-slope/(1.+2.27*length(slope)));
 // The three tall windows produce separate highlights on the glaze.
 vec3 eye=normalize(CAMERA_POSITION_WORLD-site);
 vec3 n=mat3(INV_VIEW_MATRIX)*NORMAL;
 vec3 ray=reflect(-eye,n);
 vec2 plane=site.xy+ray.xy*(5.35+site.z)/max(.05,-ray.z);
 float edge=min(abs(abs(plane.x)-2.62),abs(plane.x));
 float rise=.524+4.91*sqrt(max(.0,1.-edge*.613));
 float arch=(1.-smoothstep(.786,1.53,edge))*smoothstep(.404,1.131,plane.y)
            *(1.-smoothstep(rise-.47,rise+.43,plane.y))*step(ray.z,-.054);
 float glancing=pow(1.-clamp(dot(eye,n),.0,1.),4.);
 bool cooked=exposed.a>.086 && exposed.a<.921;
 vec3 ambient=cooked?relief_light(exposed,day):vec3(1.);
 ALBEDO=tint*UV2.x*mix(ambient,sqrt(ambient),.337*metal);
 ROUGHNESS=rough;
 METALLIC=metal;
 SPECULAR=.451;
 AO=cooked?1.-clamp(.37*exposed.r+.56*exposed.g,.0,.75):1.;
 AO_LIGHT_AFFECT=.18;
 vec3 gleam=vec3(.78,.927,1.)*arch*day;
 if(wall>.0 && silver){
  // Intersect the ray with the room envelope before looking it up
  // from the stone's eye. Reuse the same two measured reflection maps.
  vec3 face=vec3(5.11,3.68,5.33)*sign(ray)+vec3(.0,3.67,.0);
  vec3 span=abs(face-site)/max(abs(ray),vec3(.0001));
  float distance_to_wall=min(min(span.x,span.y),span.z);
  vec3 path=normalize(site+distance_to_wall*ray-vec3(-.98,1.43,-.49));
  vec3 room=reflect_room(path,day,.0,.0);
  gleam=gleam*.271+min(room,vec3(2.16))*.803;
 }
 EMISSION=gleam*wall*(.29+2.17*glancing)*AO;
}
