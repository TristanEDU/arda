shader_type spatial;
uniform sampler2D limestone: source_color, filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D hammer: hint_normal, filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D weather: source_color, filter_linear_mipmap,repeat_enable;
varying vec3 p;
varying vec3 normal_world;

void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 normal_world=MODEL_NORMAL_MATRIX*NORMAL;
}

void fragment(){
 vec3 n=normalize(normal_world);
 vec2 uv=vec2(-p.z,-p.y);
 if(abs(n.z)>.689)uv=vec2(p.x*sign(n.z),-p.y);
 else if(abs(n.y)>.713)uv=vec2(-p.z,p.x*sign(n.y));
 uv+=COLOR.r*vec2(.91,.311);
 vec3 stone=texture(limestone,.681*uv).rgb;
 vec3 tooth=texture(hammer,uv*1.17).xyz*2.-1.;
 vec3 grain=texture(weather,.328*uv+.275*stone.bg).rgb;
 float grey=dot(stone,vec3(.36,.46,.18));
 float scars=smoothstep(.068,.313,grain.g);
 float glaze=clamp(.67+scars*.263+grey*.57,.481,1.32);
 float edges=COLOR.g;
 float soot=clamp(.94-.35*smoothstep(4.451,5.571,p.y)+.21*scars,.43,1.);
 vec3 base=mix(vec3(grey),stone,.358);
 ALBEDO=(base*vec3(1.097,.936,.781)*(.68+.56*COLOR.r)+vec3(.051,.037,.024))*glaze*soot*(.63+edges*.671);
 ROUGHNESS=clamp(.924+.094*scars-.229*edges,.592,.963);
 vec3 off=vec3(0.,tooth.y,tooth.x);
 if(abs(n.z)>.689)off=vec3(-tooth.x*sign(n.z),tooth.y,0.);
 else if(abs(n.y)>.713)off=vec3(-tooth.y*sign(n.y),0.,tooth.x);
 NORMAL=normalize(NORMAL+.38*mat3(VIEW_MATRIX)*off);
 AO=mix(.424,1.,COLOR.b);
}
