shader_type spatial;
render_mode cull_disabled;
uniform sampler2D face: source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain: hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lichen: filter_linear_mipmap, repeat_enable;
uniform sampler2D skyline: source_color, filter_linear_mipmap, repeat_disable;
uniform float daylight=1.;
uniform float glow=0.;
uniform float storm=0.;
uniform float falling=0.;
uniform float ceiling=0.;
varying vec2 metres;

float seed_of(vec2 p){
 vec3 q=fract(p.xyx*vec3(.11489,.28641,.17633));
 q+=dot(q,q.yxz+41.13);
 return fract((q.x+q.z)*q.y);
}
// A raindrop makes a crown, then a pair of outward travelling ripples.
// Each cell chooses another impact point when the old wave has expired.
vec2 splash(vec2 p){
 vec2 cell=floor(p);
 float first=seed_of(cell);
 float tick=TIME*(1.46+.62*first)+first;
 float t=fract(tick);
 vec2 pos=cell+floor(tick);
 vec2 q=fract(p)-.5-(vec2(seed_of(pos.yx+4.77),seed_of(pos))-.5)*.47;
 float r=length(q)*(1.+.029*sin(q.x*27.+q.y*13.+first*139.78));
 float radial=r-(.291+.12*first)*t;
 float envelope=smoothstep(.0,.069,t)*(1.-smoothstep(.114,.873,t));
 vec2 local=abs(fract(p)-.5);
 float edge=1.-smoothstep(.418,.5,max(local.x,local.y));
 float strength=sin((57.+31.*first)*radial)*exp(-159.*radial*radial)*(.428+.613*first);
 return q/(.026+r)*(strength*envelope*edge);
}
vec3 reflection(vec2 p,vec3 d){
 // Intersect the stone screen and front rail. The mountains are only
 // visible in reflections that clear the balustrade and the columns.
 float range=(-8.34-p.y)/min(-.001,d.z);
 float over=smoothstep(.769,1.38,range*d.y);
 float edge=abs(p.x+range*d.x);
 float valley=over*(1.-smoothstep(3.31,4.07,edge))*smoothstep(.0,.21,-d.z);
 float a=atan(d.x,-d.z);
 float u=.497+a*(.313-.048*smoothstep(.42,1.66,abs(a)));
 float v=.428-asin(clamp(d.y,-1.,1.))*.94;
 vec3 snow=textureLod(skyline,vec2(u,v),3.8).rgb;
 vec3 day=mix(snow,vec3(.356,.43,.505),ceiling*.875);
 vec3 light=day*mix(vec3(.154,.225,.38),vec3(1.),daylight);
 float sill=(-5.35-p.y)/max(.001,d.z);
 float across=p.x+d.x*sill;
 float band=smoothstep(.047,.243,abs(mod(across,2.62)-1.31));
 float open=band*(1.-smoothstep(3.79,4.08,abs(across)))*(1.-smoothstep(3.1,4.76,d.y*sill))*step(.0,d.z);
 vec3 study=vec3(.143,.079,.044)*open*(.614+.556*(1.-daylight));
 vec3 cloud=mix(vec3(.017,.029,.046),vec3(.144,.197,.239),daylight);
 return mix(mix(cloud,study,smoothstep(-.17,.037,d.z)),light,valley);
}

void vertex(){metres=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
void fragment(){
 vec2 p=metres;
 float top=COLOR.g;
 float worn=COLOR.r;
 vec3 slab=texture(face,UV).rgb;
 vec2 cuts=texture(grain,UV).rg*2.-1.;
 vec3 moss=texture(lichen,p*.476).rgb;
 float fleck=texture(lichen,p.yx*1.47).g;
 float open=(1.-smoothstep(-6.24,-5.61,p.y+.219*moss.r-.108*fleck))*(1.-smoothstep(3.14,4.02,abs(p.x)));
 float wet=clamp(open*storm*(1.24+.26*COLOR.b-.563*moss.g),.0,1.);
 float wash=texture(lichen,p*.17+.425).g;
 float pit=texture(lichen,p*.694+UV*.174).g;
 float soil=.316*moss.b+.134*fleck+.134*COLOR.b+.134*(1.-top)+.321*wash+.125*pit;
 float pool=smoothstep(.715,.954,soil+.367*wet)*wet;
 vec3 stone=slab*mix(vec3(.644,.597,.492),vec3(.714,.697,.638),moss.b);
 vec3 tone=stone*(worn+.146*(fleck-.377))*(.411+.589*top)*(1.-.502*wet);
 ALBEDO=tone;
 vec2 perturb=cuts*(.422-.151*wet)*(1.-.863*pool);
 if(falling>.006 && open>.0 && top>.33){
  vec2 ring=splash(6.35*p)+.814*splash(8.492*p+.411);
  perturb+=ring*falling*open*(.063+.119*pool);
 }
 vec3 plane=normalize(vec3(perturb.x,1.,-perturb.y));
 NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(perturb.x,0.,-perturb.y)*top);
 ROUGHNESS=clamp(.737+.112*fleck-.206*wet-.420*pool,.165,.963);
 SPECULAR=.281+.096*wet;
 AO=.61+.39*top;
 if(wet>.008){
  vec3 eye=normalize(CAMERA_POSITION_WORLD-vec3(p.x,.002,p.y));
  vec3 ray=reflect(-eye,plane);
  float film=.058+.514*pow(1.-max(.0,dot(eye,plane)),3.);
  vec3 light=reflection(p,ray)*mix(vec3(1.),vec3(1.,.646,.361),glow);
  EMISSION=light*(.244*wet+1.386*pool)*film*top;
 }
}
