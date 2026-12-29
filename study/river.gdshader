shader_type spatial;
render_mode cull_disabled;

uniform float swollen=.0;
uniform float rain=.0;
varying vec2 bed;
float seed(vec2 p){
 vec3 a=fract(p.xyx*vec3(.149,.173,.184));
 a+=dot(a,a.yzx+32.01);
 return fract((a.x+a.y)*a.z);
}
float ripple(vec2 p){
 vec2 i=floor(p);
 vec2 f=fract(p);
 f=f*f*(3.-2.*f);
 return mix(mix(seed(i),seed(i+vec2(1,0)),f.x),mix(seed(i+vec2(0,1)),seed(i+1.),f.x),f.y);
}
void vertex(){
 bed=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment(){
 // The river flows toward the observer between the same eroded banks
 // used by the geometry. Outer eddies turn more slowly than the run.
 float z=bed.y;
 float course=.923*sin(z*.189+1.75)+.73*sin(z*.328+.6);
 float x=bed.x-course;
 float broad=smoothstep(22.,33.,-z)*(1.-smoothstep(38.,51.,-z));
 float bank=3.45+.033*(-z-8.)+broad*2.879;
 float margin=abs(x)/bank;
 float bankFoam=smoothstep(.525,1.,margin);
 vec2 p=vec2(x,z);
 float standing=ripple(p*vec2(1.53,.93));
 float fold=.38*sin(x*2.63+z*.57)+.54*standing;
 float surge=TIME*1.69;
 vec2 q=vec2(x*2.38+.34*fold,(z-surge+fold*.089)*1.02);
 float swirl=ripple(q*.71);
 float pressure=ripple(1.38*q+vec2(1.46,1.28)*swirl);
 float fine=ripple(p*vec2(5.91,12.87)-vec2(.55,6.97)*TIME+vec2(swirl+.83*fold,1.62*pressure));
 float stream=ripple(q*vec2(3.46,1.17)+pressure+vec2(0.,-TIME*1.27));
 float pools=length(vec2(abs(bed.x)-6.31,(z+33.56)*.865));
 float boil=1.-smoothstep(.37,4.13,pools+.66*(swirl-.5));
 float pulse=cos(pools*5.7-TIME*4.22+fold*.79);
 float crest=mix(.17,.54,boil)*pulse*boil;
 float rapids=.29*standing+.292*pressure+.239*fine+.173*stream;
 float white=smoothstep(.692-.086*swollen,.893-.056*swollen,rapids+boil*.292+crest*.235+bankFoam*.116);
 vec3 deep=mix(vec3(.016,.049,.046),vec3(.037,.164,.153),.39+.45*swirl-.32*bankFoam);
 vec3 glint=vec3(.11,.176,.214)*smoothstep(.43,.931,.46*fine+.54*pressure);
 vec3 foam=mix(vec3(.29,.447,.462),vec3(.82,.831,.795),fine);
 ALBEDO=mix(deep+glint*(1.-.44*rain),foam,white);
 ROUGHNESS=.21+.19*pressure+.19*white+.123*rain;
 float nx=.188*(swirl-.5)+.048*(fine-.5)+.028*white;
 float ny=.199*(fine-.5)+.094*(pressure-.5)+.044*pulse*boil;
 NORMAL_MAP=vec3(vec2(.5)+vec2(nx,ny)*(1.+rain*.34),.976);
}
