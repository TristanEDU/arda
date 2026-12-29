shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled;

// Local contact and atmospheric perspective for the mobile renderer.
// Reconstruct the visible surface from the reverse-Z depth buffer.
uniform sampler2D color_copy : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D scene_z : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D beech:source_color,filter_linear_mipmap,repeat_disable;
uniform float sun = 1.;
uniform float rain = 0.;
uniform float haze = .2;
uniform float strength = .68;
uniform bool traced = false;
uniform bool has_rest=false;
uniform sampler2D resting:filter_linear_mipmap,repeat_disable;
uniform bool magnify = false;
uniform float dioptre = 0.;
uniform float field_ratio = 1.;
uniform bool preview_depth = false;
uniform sampler3D study_lux : filter_linear,repeat_disable;
uniform sampler3D desk_lux : filter_linear,repeat_disable;
uniform vec3 study_origin;
uniform vec3 study_span;
uniform float study_bias;
uniform vec3 desk_origin;
uniform vec3 desk_span;
uniform float desk_bias;
uniform bool land = false;
uniform sampler3D valley_lux : filter_linear,repeat_disable;
uniform vec3 valley_origin;
uniform vec3 valley_span;
uniform float valley_bias;
uniform float azimuth=161.;
// Integrate only the illuminated air between the eye and the first
// visible surface. The local grid resolves occlusion by the three arches,
// window tracery, beams, furniture and woven hangings.
#include "res://window.gdshaderinc"
#include "res://stratus.gdshaderinc"
uniform float shaft_power=1.;
// Sample alternating portions of the integral at two adjacent pixels.
// The depth and value must be independent of any shader derivatives.
// Interleaving only across columns avoids relying on vertical orientation.
float partner_sign(vec2 pixel) {
 return 1.-2.*mod(floor(pixel.x),2.);
}
float gather(float value,float depth,vec2 pixel,float tolerance) {
 vec2 sample_pair=vec2(value,depth);
 vec2 delta=dFdxFine(sample_pair)*partner_sign(pixel);
 float same=1.-smoothstep(tolerance*.26,tolerance,abs(delta.y));
 return value+delta.x*(.5*same);
}
vec3 scatter(vec3 src,vec3 p,vec3 eye,vec2 pixel) {
 float clear_air=sun*direct_light*(1.-.25*min(1.,haze))*shaft_power;
 if(!air_ready || clear_air<.01 || magnify)return src;
 vec3 view=p-eye;
 float deep=length(view);
 view/=max(.001,deep);
 // Clip to the volume. Outside it the moving weather takes over.
 vec3 inverse_direction=sign(view)/max(vec3(.00001),abs(view));
 vec3 near_t=(air_origin-eye)*inverse_direction;
 vec3 far_t=near_t+air_span*inverse_direction;
 vec3 upper=max(far_t,near_t);
 vec3 lower=min(far_t,near_t);
 float front=max(.0,max(lower.x,max(lower.y,lower.z)));
 float back=min(deep,min(upper.x,min(upper.y,upper.z)));
 float distance=max(0.,back-front);
 float sum=.0;
 vec2 pair=vec2(floor(pixel.x*.5),pixel.y);
 float k=fract(52.982*fract(dot(pair,vec2(.06711,.005837))));
 const int STEPS=5;
 float stride=distance/float(STEPS);
 float origin=.092+.312*k+.25*(1.-partner_sign(pixel));
 vec3 start=eye+view*(front+origin*stride);
 // Transform the whole ray once. Keep the filter footprint within
 // the selected brick, including positions at the boundary.
 vec3 brick_scale=vec3(1./3.,.5,1.);
 vec3 offset=vec3(block,0.)*brick_scale;
 vec3 half_texel=vec3(.5)/vec3(textureSize(air_lux,0));
 vec3 a=offset+half_texel;
 vec3 b=offset+brick_scale-half_texel;
 vec3 step_tex=view*stride/air_span*brick_scale;
 vec3 tex=offset+(start-air_origin)/air_span*brick_scale;
 for(int i=0;i<STEPS;i++){
  float f=float(i);
  vec3 point=clamp(tex+f*step_tex,a,b);
  float air=1.-smoothstep(-4.1,2.43,start.z+f*view.z*stride)*.846;
  sum+=dot(textureLod(air_lux,point,.0),weights)*air;
 }
 float light=gather(sum*stride,distance,pixel,.34);
 if(distance<=.0)return src;
 float cos_theta=max(.0,dot(view,toward_sun));
 float phase=.199+cos_theta*cos_theta*.978+pow(cos_theta,12.)*1.298;
 vec3 colour=mix(vec3(.908,.925,1.),vec3(1.,.467,.165),afterglow);
 float extinction=1.-exp(-.0049*distance*clear_air);
 // The sky is already bright at the exposure of the room.
 float bright=smoothstep(.059,.49,dot(src,vec3(.282,.62,.098)));
 vec3 glow=colour*(light*phase*.0144+.000159*distance)*clear_air*(1.-.756*bright);
 return src*(1.-extinction)+glow;
}

float distance_to_edge(vec3 p){
 vec3 edge=min(p,1.-p);
 return min(edge.x,min(edge.y,edge.z));
}
// Light through the leadwork falls toward the stair shaft.
vec3 transmission(vec3 p,vec3 n,vec3 src) {
 float dist=5.396-p.z;
 if(dist<.035||dist>1.78||p.x<1.8||p.y<1.44)return src;
 vec2 u=(p.xy+vec2(.37,.726)*dist-vec2(3.422,2.74))/vec2(1.644,2.668)+vec2(.5,0.);
 float edge=min(min(u.x,u.y),min(1.-u.x,1.-u.y));
 if(edge<=.0)return src;
 float luminous=.57+.42*sqrt(1.-abs(u.x*2.-1.));
 float gate=(1.-smoothstep(luminous-.023,luminous,u.y))*smoothstep(.0,.034,edge);
 float facing=max(0.,dot(n,vec3(.28,.561,.772)));
 vec3 colored=textureLod(beech,1.-u,1.8+dist*2.3).rgb;
 return src+sqrt(max(src,vec3(.006)))*colored*gate*facing*(1.-smoothstep(.765,1.73,dist))*sun*.86*direct_light;
}

// The wider window field keeps the *direction* of incoming sky. Seven
// solar angles represent light after it has struck a flag or timber.
// The remaining scalar is the same transport from the grate by the chair.
uniform sampler3D daylight_lux:filter_linear,repeat_disable;
uniform vec3 daylight_origin;
uniform vec3 daylight_span;
uniform float daylight_bias;
uniform bool reflected=false;
uniform float flame=1.;
uniform vec4 morning_weights;
uniform vec3 evening_weights;
vec3 window_fill(vec3 original,vec3 surface,vec3 normal,vec3 lit,vec4 old,float access) {
 vec3 coord=(surface+normal*(daylight_bias*.702)-daylight_origin)/daylight_span;
 float inside=smoothstep(.0,.042,distance_to_edge(coord));
 if(inside<=.0)return lit;
 vec3 edge=vec3(1.5,.5,.5)/vec3(textureSize(daylight_lux,0));
 coord=clamp(coord,edge,1.-edge);
 coord.x*=.3333333333;
 vec4 angles=textureLod(daylight_lux,coord,0.);
 vec4 rise=textureLod(daylight_lux,coord+vec3(.3333333333,.0,.0),0.);
 vec4 fall=textureLod(daylight_lux,coord+vec3(.6666666667,.0,.0),0.);
 vec3 direction=angles.xyz*2.-1.;
 direction*=abs(direction)*1.5;
 float aperture=angles.a*angles.a*1.5;
 // Project the visible window onto this face. The wider the angular
 // distribution the more light reaches a surface at grazing incidence.
 float lobe=dot(normal,direction);
 float breadth=max(.0,aperture*aperture-dot(direction,direction));
 float rim=.5*(lobe+sqrt(lobe*lobe+.394*breadth));
 float visible=max(.0,.193*aperture+rim*1.413);
 float solar=dot(rise*rise,morning_weights)+dot(fall.xyz*fall.xyz,evening_weights);
 float hearth=fall.w*fall.w*mix(1.,flame,.74);
 float blue=(.116+sun*.884)*(1.-.429*ceiling);
 float indirect=solar*(.09+sun*.91)*direct_light;
 vec3 sun_tint=mix(vec3(1.,.79,.502),vec3(1.,.363,.108),afterglow);
 vec3 sky_tint=mix(vec3(.584,.803,1.185),vec3(.696,.825,1.02),ceiling);
 vec3 room_lamps=vec3(.89,.403,.135)*(old.b*.667+old.a*.506);
 vec3 overhead=sky_tint*blue*(.511*old.g+visible*1.804);
 vec3 bounced=indirect*sun_tint*4.21+hearth*vec3(4.36,1.583,.517);
 vec3 albedo=sqrt(max(original,vec3(.0)));
 vec3 result=original*(vec3(.373+.138*sun)+overhead+room_lamps+bounced);
 vec3 wash=sky_tint*blue*(.123*visible+.086*old.g)+bounced*.112;
 result+=albedo*(wash+vec3(.091,.047,.014)*old.a);
 return mix(lit,result*access,inside);
}

vec3 local_light(vec3 src,vec3 p,vec3 n){
 vec3 pos=(p+n*study_bias*.66-study_origin)/study_span;
 float room=smoothstep(-.012,.031,distance_to_edge(pos));
 if(room==0.)return src;
 vec4 light=textureLod(study_lux,pos,0.);
 vec3 dp=(p+n*desk_bias*.73-desk_origin)/desk_span;
 float desk=smoothstep(.012,.079,distance_to_edge(dp));
 if(desk>0.){
  vec4 lit=textureLod(desk_lux,dp,0.);
  light=mix(light,lit,desk);
 }
 float horizon=light.g*(.225+.77*sun)*(1.-.42*ceiling);
 float opens=smoothstep(.088,.684,light.r);
 float access=mix(.22,1.025,opens);
 vec3 sky=vec3(.84,.981,1.18)*horizon;
 vec3 candles=vec3(.77,.37,.133)*(light.b*.56+light.a*.51);
 vec3 light_color=vec3(.424+.192*sun)+sky+candles;
 // Protect glowing fittings from the diffuse attenuation.
 float glazing=smoothstep(.45,1.55,max(src.r,max(src.g,src.b)));
 vec3 fresh=src*light_color*access;
 fresh+=sqrt(max(src,vec3(0.)))*(vec3(.032,.059,.078)*horizon+vec3(.086,.049,.012)*light.a)*access;
 if(reflected)fresh=window_fill(src,p,n,fresh,light,access);
 return mix(src,fresh,room*(1.-glazing));
}

// At this distance the engine's two cascades have ended. The channels
// carry hemispherical access, morning, midday and evening sun visibility.
vec3 skylight(vec3 p,vec3 n,vec3 src){
 vec3 loc=(p+n*valley_bias*.75-valley_origin)/valley_span;
 float w=smoothstep(.0,.057,distance_to_edge(loc))*smoothstep(8.51,12.86,-p.z);
 if(w<=.0)return src;
 vec4 sample_lux=textureLod(valley_lux,loc,0.);
 float u=clamp((azimuth-138.)/27.,.0,2.);
 float solar=mix(sample_lux.g,sample_lux.b,smoothstep(.0,1.,u));
 solar=mix(solar,sample_lux.a,smoothstep(1.,2.,u));
 float sky=smoothstep(.071,.826,sample_lux.r);
 float access=.279+.87*sky;
 vec3 indirect=mix(vec3(.379,.492,.674),vec3(.851,.922,1.03),ceiling);
 vec3 beam=vec3(1.066,.883,.68)*solar*direct_light;
 vec3 tone=access*(indirect+beam*(.36+.64*sun));
 vec3 local=src*tone+vec3(.0028,.0076,.012)*sky;
 // Leave lit windows visible through the dusk.
 float window=smoothstep(.44,1.49,max(src.r,max(src.g,src.b)));
 return mix(src,local,w*(1.-window));
}
void vertex(){
 POSITION = vec4(VERTEX.xy,1.,1.);
}
float z_at(vec2 uv,vec2 projection) {
 float raw=textureLod(scene_z,uv,0.).r;
 return 1./(projection.x*max(raw,.00003)+projection.y);
}
// Circle of confusion measured in the plane of the image. The focus
// distance moves between the selected lantern and the horizon. Keep a
// sharp fore-edge by rejecting taps that cross onto the focused object.
vec3 focal_sample(vec3 center,vec2 uv,float z,vec2 clip,vec2 slope,vec2 pixels){
 float difference=abs(1./max(.7,z)-dioptre);
 float image_radius=.5*pixels.y*.029/slope.y;
 float r=min(4.2*pixels.y/(1080.*field_ratio),image_radius*difference);
 if(r<.73)return center;
 vec2 jump=vec2(r)/pixels;
 vec3 sum=center*1.039;
 float total_weight=1.039;
 vec2 stepv=vec2(.435,.06);
 mat2 turn=mat2(vec2(-.737369,.67549),vec2(-.67549,-.737369));
 for(int i=0;i<10;i++){
  vec2 sample_at=clamp(uv+stepv*jump,vec2(.0),vec2(1.));
  float far_z=z_at(sample_at,clip);
  float radius=abs(1./max(.7,far_z)-dioptre)*image_radius;
  float weight=smoothstep(.18,.92,radius/r);
  sum+=weight*textureLod(color_copy,sample_at,0.).rgb;
  total_weight+=weight;
  stepv=turn*stepv*1.093;
 }
 return mix(center,sum/total_weight,smoothstep(.73,1.58,r));
}
void fragment(){
 vec2 uv=SCREEN_UV;
 vec3 source=textureLod(color_copy,uv,0.).rgb;
 // Perspective, reverse Z. The varying screen ray has two linear
 // terms. Only the reciprocal distance needs another depth lookup.
 vec2 clip=vec2(INV_PROJECTION_MATRIX[2].w,INV_PROJECTION_MATRIX[3].w);
 vec2 slope=vec2(INV_PROJECTION_MATRIX[0].x,INV_PROJECTION_MATRIX[1].y);
 vec3 ray=vec3((uv*2.-1.)*slope+INV_PROJECTION_MATRIX[3].xy,-1.);
 float z=z_at(uv,clip);
 if(magnify && dioptre>=.0)source=focal_sample(source,uv,z,clip,slope,VIEWPORT_SIZE);
 vec3 p=ray*z;
 vec3 dx=dFdx(p);
 vec3 dy=dFdy(p);
 vec3 n=normalize(cross(dy,dx));
 n*=sign(dot(n,-p));
 float occ=0.;
 if(z<12.5 && strength>0.) {
  float pixsize=clamp(165./max(z,.8),8.,96.);
  float k=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.005837))));
  float ang=k*6.283;
  vec2 d=vec2(cos(ang),sin(ang));
  for(int i=0;i<14;i++) {
   float q=(float(i)+.5)/14.;
   d=mat2(vec2(-.73737,.67549),vec2(-.67549,-.73737))*d;
   vec2 delta=d*(2.+pixsize*q*q)/VIEWPORT_SIZE;
   vec3 v=vec3(ray.xy+delta*(slope*2.),-1.)*z_at(uv+delta,clip)-p;
   float dist2=dot(v,v)+.000001;
   float direction=max(0.,dot(v,n)*inversesqrt(dist2)-.095);
   occ+=direction*smoothstep(.000001,.000036,dist2)*(1.-smoothstep(.002,.126,dist2));
  }
  occ*=1.-smoothstep(9.,12.5,z);
 }
 float ao=max(.195,exp(-occ*.366*strength));
 vec3 mist=mix(vec3(.027,.048,.081),vec3(.356,.452,.53),sun);
 mist*=1.-.42*ceiling;
 float depth=length(p);
 vec3 world_position=(INV_VIEW_MATRIX*vec4(p,1.)).xyz;
 float bank=mix(1.63,.413,smoothstep(-14.,18.,world_position.y));
 float distance_scale=max(0.,depth-9.)*(.00106+haze*.00344);
 if(has_clouds && z>374.){
  vec3 dir=normalize(mat3(INV_VIEW_MATRIX)*ray);
  float span=east(dir);
  bool open_sky=textureLod(scene_z,uv,0.).r<=.0000001;
  if(span>.0 && open_sky)source=mix(source,high_air(dir,2.*slope.y/VIEWPORT_SIZE.y),span);
  if(ceiling>.114){
   vec3 sky=cumulus(source,dir,INV_VIEW_MATRIX[3].xyz,FRAGCOORD.xy,open_sky);
   source=mix(source,sky,smoothstep(.114,.41,ceiling));
  }
 }else if(has_clouds && z>9. && haze>.0){
  float patches=low_fog(world_position,INV_VIEW_MATRIX[3].xyz);
  distance_scale*=mix(1.,patches,smoothstep(.0,.97,haze)*.71);
 }
 float fog=(1.-exp(-distance_scale*bank))*(1.-smoothstep(250.,392.,depth));
 if(traced && z<104.){
  vec3 normal=mat3(INV_VIEW_MATRIX)*n;
  if(z<17.)source=transmission(world_position,normal,local_light(source,world_position,normal));
  // A surface chart in room coordinates. Keep the grazed edge of each
  // fixing and the broader shade from the bunches separate from the
  // light on the stairs. Leave the rest of the study untouched.
  if(has_rest && abs(world_position.x-5.395)<.005 && normal.x<-.79 &&
     world_position.z>2.35 && world_position.y<3.26){
   vec2 sheet=(world_position.zy-vec2(2.35,0.))/vec2(3.16,3.26);
   vec4 veil=texture(resting,sheet);
   float blend=smoothstep(.0,.038,sheet.x)*(1.-smoothstep(.935,.995,sheet.y));
   float blocked=veil.x*.69+veil.y*.76+veil.z*(.239+.141*sun)+veil.w*.56;
   float falloff=1.-smoothstep(.91,2.8,length(world_position.zy-vec2(2.025,1.573)));
   vec3 reflection=vec3(.352,.199,.083)*falloff*(1.-veil.w);
   source*=mix(vec3(1.),(1.084+reflection)*exp(-blocked),blend);
  }
  if(land && world_position.z< -8.5)source=skylight(world_position,normal,source);
 }
 if(magnify){
  // Keep the distant sky luminous but give the stone and metal room
  // below the highlights. The eyepiece sees through the same rain.
  float glass=1.-smoothstep(144.,373.,depth);
  float y=max(.0001,dot(source,vec3(.2126,.7152,.0722)));
  float bounce=glass/(1.+y*6.);
  source+=bounce*(source*.249+vec3(.001,.002,.004));
  fog*=.545;
  source*=.91+.09*glass;
 }
 // Window light brings out cool, worn edges. Retain the warm
 // pools of candlelight and the low night value of the corners.
 float within=smoothstep(-5.467,-4.246,world_position.z)*(1.-smoothstep(5.21,5.66,abs(world_position.x)));
 float wall=clamp(abs(world_position.x)*.24,.0,1.);
 float key=dot(source,vec3(.30,.59,.11));
 vec3 cast=mix(vec3(.841,.937,1.057),vec3(.978,1.018,1.061),smoothstep(.06,.63,key));
 vec3 day=source*cast;
 day=mix(day,vec3(key),.118+.057*wall);
 source=mix(source,day,.93*within*sun);
 vec3 scene=mix(source*ao,mist,fog);
 scene=scatter(scene,world_position,INV_VIEW_MATRIX[3].xyz,FRAGCOORD.xy);
 float edge=dot(uv-.5,uv-.5)*field_ratio*field_ratio;
 ALBEDO=scene*(1.038-.39*edge);
 if(preview_depth && magnify)ALBEDO=vec3(depth*.006,smoothstep(365.,375.,z),smoothstep(.0,72.,depth));
 ALPHA=1.;
}
