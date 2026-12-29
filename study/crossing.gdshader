shader_type spatial;
render_mode cull_disabled;
uniform sampler2D stone:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D stains:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D lime:source_color,filter_linear_mipmap,repeat_enable;
uniform vec4 torch=vec4(100.,100.,100.,0.);
uniform vec3 shadow_at=vec3(100.);
varying vec3 place;
void vertex(){
 place=VERTEX;
 if(COLOR.g>.55){
  VERTEX.z+=.034*sin(2.77*place.y+1.23*TIME+cos(.886*TIME+place.x));
  VERTEX.x+=.022*sin(place.y+TIME*1.71);
 }
}
void fragment(){
 if(dot(NORMAL,VIEW)<.0)NORMAL=-NORMAL;
 vec3 p=place;
 float type=floor(COLOR.g*10.+.5);
 vec2 wall=vec2(p.x+.279*p.z,p.y-p.z*.376);
 vec3 blocks=texture(stone,wall*.181).rgb;
 vec3 marble=texture(lime,wall*.383).rgb;
 vec3 rock=texture(stains,wall*.057).rgb;
 float wet=1.-smoothstep(-20.767,-5.386,p.y);
 float moss=1.-smoothstep(.051,.161,rock.g);
 float patina=mix(.127,.863,wet)*moss;
 vec3 clay=blocks*vec3(.863,.824,.799)*1.68;
 vec3 edging=marble*vec3(.941,.931,.941)*.966;
 if(type>.5)clay=mix(clay,edging,.726);
 if(type>1.5)clay=edging*1.318;
 if(type>2.5)clay=vec3(.73,.389,.093)*(.535+marble.g);
 if(type>3.5)clay=blocks*vec3(.719,.662,.576);
 if(type>4.5){
  float tile=.5+.5*cos(p.y*66.);
  clay=vec3(.076,.179,.156)*(.553+.344*tile+.524*marble.r);
 }
 if(type>5.5)clay=vec3(.108,.181,.041)*(.62+marble.g);
 if(type>6.5)clay=vec3(.422,.258,.063);
 vec3 skin=mix(clay,rock*vec3(.437,.517,.382),patina);
 ALBEDO=skin*COLOR.r*(.81+.624*rock.r)*(1.-wet*.487);
 vec3 delta=p-torch.xyz;
 float falloff=max(0.,1.-.26*dot(delta,delta));
 EMISSION=skin*vec3(1.,.477,.164)*torch.w*falloff*falloff/(.31+dot(delta,delta));
 vec3 shade=(p-shadow_at)*vec3(1.21,3.4,1.9);
 ALBEDO*=.417+.583*smoothstep(.03,.875,dot(shade,shade));
 ROUGHNESS=.821-.242*wet;
 METALLIC=type==3.? .721 : .0;
 SPECULAR=.287+.24*wet;
}
