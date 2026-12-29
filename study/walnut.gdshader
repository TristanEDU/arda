shader_type spatial;
render_mode cull_disabled;
uniform sampler2D board : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D grain : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D wear : filter_linear_mipmap,repeat_enable;
#include "res://worktop.gdshaderinc"
varying vec3 p;

void vertex(){
 p=VERTEX;
}
void fragment(){
 vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
 vec2 plan=vec2(p.x/3.75+.5,(p.z+1.28)/1.36);
 vec2 edge=vec2(abs(p.x),abs(p.z+.6));
 vec2 left=vec2(1.875,.68)-edge;
 float top=smoothstep(.729,.916,n.y);
 float outer=min(left.x,left.y);
 vec2 rim=vec2(abs(n.z)>.59?plan.x:plan.y*.42+.216,.873+(1.05-p.y)*.81);
 vec2 map=top>.88?plan:rim;
 vec3 wood=texture(board,map).rgb;
 vec2 dx=vec2(1./2048.,0.);
 vec2 dy=vec2(0.,1./756.);
 vec2 slope=vec2(texture(board,map-dx).r-texture(board,map+dx).r,
                 texture(board,map-dy).r-texture(board,map+dy).r);
 vec2 st=vec2(map.x*4.7,map.y*3.79);
 vec2 fine=texture(grain,st).rg*2.-1.;
 float rough=texture(wear,st*.21+vec2(.15,.622)).r;
 float patina=texture(wear,st*1.06).g;
 float scars=smoothstep(.652,.809,.47*rough+.53*patina);
 float polished=1.-smoothstep(.021,.086,outer+.011*(rough-patina));
 float rub=polished*(.62+.44*scars);
 vec2 cut=slope*.617+fine*vec2(.113,.203);
 vec3 axis=abs(n.z)>.59?vec3(cut.x,cut.y,0.):vec3(0.,cut.y,cut.x);
 n=normalize(n+mix(axis,vec3(cut.x,0.,cut.y),top));
 NORMAL=mat3(VIEW_MATRIX)*n;
 vec3 timber=wood*mix(vec3(.772,.771,.732),vec3(1.04,1.016,.978),top);
 timber*=.794+.311*patina+.176*rough;
 timber=mix(timber,vec3(.301,.151,.061),rub*(.061+.29*scars));
 float rimLight=pow(clamp(1.-abs(dot(NORMAL,VIEW)),0.,1.),4.);
 float basin=1.-smoothstep(.014,.064,abs(p.y-.976));
 vec2 shade=mix(vec2(1.),work_light(p,0),top);
 ALBEDO=timber*mix(1.,.65,basin*(1.-top))*shade.x;
 AO=shade.y;
 AO_LIGHT_AFFECT=.298;
 SPECULAR=.49*shade.y;
 ROUGHNESS=clamp(.526+rough*.168-.102*polished+.076*patina-.086*scars,.28,.779);
 METALLIC=.023;
 CLEARCOAT=(.15+.159*polished+.067*rimLight)*shade.y;
 CLEARCOAT_ROUGHNESS=.37+.18*scars;
}
