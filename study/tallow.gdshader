shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D flour : repeat_enable,filter_linear_mipmap;
uniform sampler2D brass : repeat_enable,filter_linear_mipmap;
uniform sampler2D scratches : hint_normal,repeat_enable,filter_linear_mipmap;
varying vec3 local;
varying float beat;

void vertex(){
 local=VERTEX;
 float phase=dot(MODEL_MATRIX[3].xyz+vec3(.002,VERTEX.y+UV.x+.045,.0),vec3(17.6,8.1,12.03));
 beat=.929+.052*sin(phase+TIME*10.6)+.091*sin(phase*.73+TIME*6.15);
}
void fragment(){
 vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
 float face=abs(dot(NORMAL,VIEW));
 float level=UV2.x;
 vec2 q=local.xy*4.17+local.zz*vec2(.752,-3.441)+vec2(UV.y,.26);
 vec2 p=local.zy*7.91+local.xx*vec2(-3.127,2.425);
 float fleck=texture(flour,q).g;
 float film=texture(brass,p.yx*.568).r;
 vec2 pits=texture(scratches,q*1.32).rg*2.-1.;
 vec2 scoring=texture(scratches,p.yx*2.6).rg*2.-1.;
 if(level>.54){
  // Approximate the path through warm translucent wax using thickness
  // below the melt and the angle of the eye. Keep the foot opaque.
  float overlap=smoothstep(.683,.72,level)*(1.-smoothstep(.757,.784,level));
  float pool=smoothstep(.794,.83,level)*(1.-smoothstep(.884,.92,level));
  float thin=pow(1.-face,2.);
  float heat=exp(-max(0.,UV.x+.002)*mix(24.,18.,thin));
  heat=heat*heat*.721+heat*.44;
  float grease=clamp(pool+.37*overlap+heat*.41,0.,1.);
  float oil=clamp(.142+.704*UV.y+.227*film,.0,1.);
  vec3 wax=mix(vec3(.502,.247,.063),vec3(.634,.512,.318),oil);
  vec3 base=mix(wax,vec3(.735,.561,.294),overlap*.36);
  base*=.768+.312*fleck+.146*film;
  base=mix(base,vec3(.427,.196,.058),pool*.66);
  ALBEDO=base*UV2.y*(.87+.144*thin);
  EMISSION=beat*(.51+.23*thin+.37*overlap)*vec3(1.,.392,.074)*heat+base*.026;
  METALLIC=0.;
  ROUGHNESS=clamp(.547+.126*film-.39*grease,.14,.723);
  SPECULAR=.381+grease*.148;
  AO=UV2.y;
  NORMAL=mat3(VIEW_MATRIX)*normalize(n+vec3(pits.x,pits.y,scoring.y)*(.069-.059*grease));
 }else{
  float edge=pow(max(.0,1.-face),1.73);
  float rot=smoothstep(.118,.601,.34*film+.73*fleck);
  float gold=smoothstep(.11,.343,level);
  vec3 metal=mix(vec3(.194,.087,.047),vec3(.674,.325,.084),gold);
  vec3 verdigris=mix(vec3(.048,.028,.019),vec3(.039,.074,.057),rot);
  ALBEDO=UV2.y*mix(metal,verdigris,rot*.796+.138*film)*(.793+.47*film+.43*edge);
  METALLIC=.91-.261*rot;
  ROUGHNESS=clamp(.347+.29*rot-.117*edge-.137*gold+.19*scoring.x,.25,.894);
  NORMAL=mat3(VIEW_MATRIX)*normalize(n+.144*vec3(pits.x,scoring.y,pits.y));
  AO=UV2.y;
 }
}
