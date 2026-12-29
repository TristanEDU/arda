// Wind and cloud are evaluated on the visible ray, after opaque depth.
// Advancing the cloud field does not rebuild the sky reflection cubemap.
uniform sampler3D strata : filter_linear, repeat_enable;
uniform sampler2D snow_line : filter_linear, repeat_disable;
uniform bool has_clouds=false;
uniform bool full_clouds=true;
uniform float ceiling=.0;
uniform float wind_clock=.0;
uniform float direct_light=1.;

vec2 profile(vec3 dir) {
 float a=atan(dir.x,-dir.z);
 float u=.497+a*(.313-.048*smoothstep(.42,1.66,abs(a)));
 u=1.-abs(mod(u,2.)-1.);
 float h=textureLod(snow_line,vec2(u,.5),0.).r;
 float v=.428-asin(clamp(dir.y,-1.,1.))*.94;
 return vec2(h-v,dir.y);
}
vec2 tufts(vec3 p,vec3 wind){
 vec2 first=textureLod(strata,p,0.).rg;
 vec3 q=p*2.216+wind*.034+vec3(.0,first.y*.067,.17);
 vec2 second=textureLod(strata,q,0.).rg;
 vec2 last=textureLod(strata,3.441*q+vec3(.18,.23,.043)+first.g*.163,0.).rg;
 return vec2(.584*first.x+.146*first.y+.22*second.x+.143*second.y+.096*last.x+.048*last.y,
             second.x*.42+.33*last.y+.25*last.x);
}

vec2 density_at(vec3 p,vec3 wind){
 if(full_clouds)return tufts(p,wind);
 vec2 a=textureLod(strata,p,0.).rg;
 vec2 b=textureLod(strata,p*2.216+wind*.034+vec3(.0,a.y*.067,.17),0.).rg;
 return vec2(.584*a.x+.146*a.y+.254*b.x+.167*b.y+.043,
             .42*b.x+.265);
}
// Above the eastern ridges there is no panorama. Trace two very high
// sheets of cirrus through the same prevailing wind as the lower cloud.
// Only the open sky gets this treatment. The peaks write their own depth.
uniform bool eastern_range=false;
float east(vec3 dir){
 return eastern_range?smoothstep(.291,.582,dir.x):.0;
}
// Fixed directions, so a point of light tracks the same patch of sky
// through a turn and through every change of focal length. Integrate its
// spread over a pixel to keep unresolved faint stars from flashing.
vec3 starlight(vec3 dir,float pixel){
 vec2 sphere=vec2(atan(dir.z,dir.x),asin(clamp(dir.y,-1.,1.)));
 vec2 q=sphere*49.;
 vec2 cell=floor(q);
 vec3 dice=fract(vec3(cell.x,cell.y,cell.x)*vec3(.1713,.1619,.1482));
 dice+=dot(dice,dice.yzx+31.112);
 vec3 tint=fract((dice.xxy+dice.yzz)*dice.zyx);
 vec2 phase=fract(q)-(.141+.718*tint.xy);
 phase.x*=max(.29,length(dir.xz));
 float d=dot(phase,phase)/(49.*49.);
 float hot=pow(tint.z,13.);
 float w=.000119+.000267*hot;
 float width=w*w+.302*pixel*pixel;
 float core=exp(-d*.56/width)+hot*.023*exp(-d*.022/width);
 float energy=.043+3.2*hot;
 vec3 hue=mix(vec3(.623,.811,1.),vec3(1.,.739,.478),tint.y*tint.x);
 return hue*core*energy*w*w/width;
}
vec3 high_air(vec3 d,float pixel){
 float rise=clamp(d.y,.0,1.);
 float light=clamp(dot(d,toward_sun),.0,1.);
 float glow=.21*pow(light,8.)+.98*pow(light,48.);
 vec3 blue=mix(vec3(.552,.691,.843),vec3(.049,.191,.395),1.-exp(-rise*3.46));
 float low_sun=afterglow*(1.-smoothstep(.0,.69,rise));
 blue=mix(blue,vec3(.975,.374,.153),low_sun*.84);
 blue+=glow*vec3(1.,.887,.759);
 vec3 drift=wind_clock*vec3(.00083,.0,.00032);
 vec3 p=d/max(.052,rise+.137);
 vec3 vane=vec3(.273*p.x+.23*p.z,.78*p.y,.697*p.z-.21*p.x);
 vec2 flax=tufts(vane-drift,drift);
 vec2 curl=textureLod(strata,3.842*vane-drift*2.+vec3(.731,.131,.73)*flax.x,0.).rg;
 float fibre=textureLod(strata,13.34*vane-drift*3.12+curl.y*.39,0.).g;
 float cloud=smoothstep(.66,1.068,flax.x+curl.x*.132+.074*fibre);
 float streak=smoothstep(.545,.87,flax.y+.134*curl.y);
 vec3 high=mix(vec3(.93,.898,.823),vec3(.972,.395,.163),afterglow*.669);
 vec3 sail=high*(.76+.366*curl.y+.484*glow+.108*fibre);
 vec3 day=mix(blue,sail,min(1.,cloud*.84+streak*.277));
 vec3 night=mix(vec3(.014,.047,.083),vec3(.005,.012,.031),rise);
 night+=(cloud+.29*streak)*vec3(.013,.026,.041);
 if(sun<.24 && ceiling<.7){
  float clear=(1.-.83*cloud-.164*streak)*(1.-smoothstep(.0,.7,ceiling));
  night+=starlight(d,pixel)*clear*(1.-smoothstep(.0,.24,sun));
 }
 vec3 sky=mix(night,day,sun);
 vec3 base=mix(vec3(.008,.018,.038),vec3(.196,.267,.361),sun);
 return mix(sky,base,1.-smoothstep(-.041,.114,d.y));
}
vec3 cumulus(vec3 old,vec3 dir,vec3 eye,vec2 pixel,bool open_sky){
 float ridge=mix(profile(dir).x,open_sky?.119:-.107,east(dir));
 float above=smoothstep(-.0084,.012,ridge);
 float base=smoothstep(.31,.983,ceiling);
 float silver=smoothstep(.47,.887,ceiling);
 float ridges=(1.-above)*smoothstep(-.434,.018,ridge);
 float grey=dot(old,vec3(.223,.649,.128));
 vec3 haze_light=mix(vec3(.016,.024,.036),vec3(.204,.245,.282),sun);
 vec3 mountain=mix(old,vec3(grey)*vec3(.501,.574,.624)+haze_light*.219,silver);
 vec3 wind=vec3(.0104,0.,.0024)*wind_clock;
 vec3 here=eye*.001;
 // Detached shreds of low cloud at the pass. A nearly level bank
 // cuts into the mountains while higher layers cross their silhouettes.
 vec3 scud_at=vec3(dir.x*.64,dir.y*1.08,dir.z*.64)-wind*.233;
 vec2 scud=tufts(scud_at,wind);
 float torn=scud.y;
 float bank=smoothstep(.48,.848,scud.x);
 float lost=(.21+.72*bank)*ridges*ceiling;
 mountain=mix(mountain,haze_light*(.72+.28*torn),lost);
 vec3 sky=mix(old,haze_light*(1.46-.11*torn),silver);
 if(above>.0){
  // March through the whole layer. Samples are staggered within
  // each segment to suppress bands at grazing angles against the snow.
  float slope=sqrt(.0043+dir.y*dir.y);
  float low_height=mix(1.13,.403,ceiling);
  float thickness=mix(.522,1.21,ceiling);
  int layers=full_clouds?19:9;
  float step_size=thickness/(float(layers)*slope);
  float key=pow(max(.0,dot(dir,toward_sun)),5.);
  float remaining=1.;
  vec3 scatter_light=vec3(0.);
  float stratum=.28+.44*fract(52.982*fract(dot(pixel,vec2(.06711,.005837))));
  for(int i=0;i<layers;i++){
   float h=(float(i)+stratum)/float(layers);
   float height=low_height+h*thickness;
   vec3 p=(dir*(height/slope)+here-wind)*vec3(.222,.243,.222);
   vec2 puff=density_at(p,wind);
   float shape=smoothstep(.0,.37,h)*(1.-smoothstep(.745,1.,h));
   float f=puff.x+.19*shape+.443*ceiling-.989;
   float density=smoothstep(.0,.477,f);
   if(density>.001){
    float extinction=1.-exp(-step_size*density*4.42);
    vec3 up=p+mix(toward_sun,vec3(.17,.95,.06),base)*.119;
    float shade=textureLod(strata,mix(up,p,full_clouds?.61:.408),0.).r;
    if(full_clouds)shade=mix(shade,textureLod(strata,up,0.).r,.4);
    float shadow=exp(-(density*.67+smoothstep(.2,.851,shade)*2.016)*(1.37-h));
    float scatter=(.18+.34*h+1.49*shadow+.184*puff.y)*(1.-.12*base);
    vec3 tint=haze_light*mix(vec3(1.),vec3(1.25,.85,.675),afterglow*(1.-base));
    vec3 edge=vec3(1.,.827,.572)*key*shadow*sun*(1.-silver)*(.42+.27*afterglow);
    scatter_light+=(tint*scatter+edge)*extinction*remaining;
    remaining*=1.-extinction;
    if(remaining<.009)break;
   }
  }
  sky=sky*remaining+scatter_light;
  // The detached lower bank is visibly darker on its underside.
  float fragmentary=smoothstep(.526,.836,tufts((dir*(.244/slope)+here-wind*.834)*.589,wind).x);
  sky=mix(sky,haze_light*(.296+.39*torn),fragmentary*.56*base);
  sky=mix(sky,haze_light*(.682+.42*torn),base*.68*(1.-smoothstep(.08,.261,dir.y)));
 }
 return mix(mountain,sky,above);
}

float low_fog(vec3 p,vec3 eye){
 // The same wind carries the undercloud past the bridge. The broad
 // band and the ragged lower veil travel at slightly different speeds.
 vec3 q=mix(eye,p,.57)*vec3(.0071,.013,.0071);
 q.xz-=wind_clock*vec2(.0098,.00231);
 vec2 n=textureLod(strata,q,.0).rg;
 float low=textureLod(strata,q*2.42+n.y*.071,.0).r;
 float body=smoothstep(.355,.723,.63*n.x+.16*n.y+.25*low);
 return (.326+1.73*body)*(1.-smoothstep(12.,64.,p.y));
}
