shader_type spatial;
render_mode cull_disabled;
uniform sampler2D walnut:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D lining:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D inlay:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D grain:hint_normal,filter_linear_mipmap,repeat_enable;
uniform float open=.0;
uniform int occupied=0;
varying vec3 pos;

void vertex(){
 pos=VERTEX;
}
void fragment(){
 vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
 bool end=abs(n.x)>.67;
 bool face=n.z>.69;
 vec2 uv=vec2(end?pos.z+.846:pos.x+.718,(end||abs(n.z)>.65)?pos.y-.312:pos.z+.8)*vec2(.648,.91);
 vec2 fine=texture(grain,uv*5.319).rg*2.-1.;
 vec3 base=texture(walnut,uv).rgb;
 float metal=.0;
 vec2 q=vec2(pos.x/1.192+.5,(pos.z+.689)/.713);
 bool leather=n.y>.88 && pos.y<.592 && min(min(q.x,q.y),min(1.-q.x,1.-q.y))>.0;
 if(leather){
  vec3 hide=texture(lining,vec2(q.x,.751+q.y*.248)).rgb;
  float gilt=smoothstep(.116,.316,hide.g);
  metal=gilt*.518;
  base=mix(vec3(.28,.668,.629)*hide.r*.421,hide,gilt);
  float fade=smoothstep(.0,.128,min(min(q.x,q.y),min(1.-q.x,1.-q.y)));
  base*=.393+.772*fade;
  // Soft footprints follow the leaves until they are lifted.
  vec2 index=floor(vec2((pos.x+.57)/.38,(pos.z+.624)/.284));
  int slot=int(clamp(index.x+3.*index.y,.0,5.));
  vec2 box=abs(pos.xz-vec2((index.x-1.)*.38,-.482+index.y*.284)-vec2(.004,.009))-vec2(.141,.077);
  if((occupied&(1<<slot))!=0)base*=.249+.751*smoothstep(.017,.058,length(max(box,vec2(.0))));
 }else if(face && pos.z>.083 && abs(pos.x)<.616){
  vec2 band=vec2(pos.x/1.232+.5,clamp((.714-pos.y)/.151,.0,1.)*.233+.009);
  vec3 pic=texture(inlay,band).rgb;
  vec2 offset=vec2(.001,.0);
  vec2 cut=vec2(texture(inlay,band-offset).r-texture(inlay,band+offset).r,
                 texture(inlay,band+offset.yx).r-texture(inlay,band-offset.yx).r);
  metal=.66*smoothstep(.091,.359,pic.g);
  n=normalize(n+vec3(cut*.679,.0));
  base=mix(base,pic,.94);
 }
 vec3 perturb=end?vec3(.0,fine.y,fine.x):vec3(fine.x,fine.y*n.z,fine.y*n.y);
 NORMAL=normalize(mat3(VIEW_MATRIX)*(n+perturb*.216));
 ALBEDO=base;
 METALLIC=metal;
 ROUGHNESS=.57-.256*metal+.146*fine.x;
 SPECULAR=.45+.192*metal;
 EMISSION=base*(.154+.06*open+metal*.437);
}
