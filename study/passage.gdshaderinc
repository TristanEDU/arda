// Deposits, worn polish, ash and absorbed liquid share their world
// position over the cloth and stone. Each strip covers two by four m.
uniform sampler2D passage:filter_linear_mipmap_anisotropic,repeat_disable;
uniform bool tracked=false;
vec4 residue(vec2 p){
 if(!tracked)return vec4(.0);
 bool west=p.x<.0;
 vec2 q=west?p+vec2(4.,1.55):p+vec2(-2.,.65);
 vec2 ends=min(q,vec2(2.,4.)-q);
 float share=smoothstep(.0,.107,min(ends.x,ends.y));
 vec2 st=clamp(q*.25,vec2(.0),vec2(.5,1.));
 return texture(passage,st+vec2(west?.0:.5,.0))*share;
}
