shader_type spatial;
// Each stone has its own length of the quarry, even at a shared joint.
// The decoration belongs to the curved face and follows the mitre.
uniform sampler2D pattern:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D limestone:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D blocks:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D branch:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 loc;
void vertex(){loc=VERTEX;}
void fragment(){
 float kind=floor(COLOR.g*10.+.5);
 float ornament=step(.5,kind)*(1.-step(4.5,kind));
 float metal=step(5.5,kind)*(1.-step(6.5,kind));
 vec3 natural=texture(limestone,UV2).rgb;
 vec2 mark=vec2(.009+.982*UV.x,clamp((kind-1.)*.25+.007+UV.y*.236,.003,.997));
 vec3 chisel=texture(pattern,mark).rgb;
 vec3 wood=texture(branch,UV2).rgb;
 vec3 raw=natural*.486;
 if(kind>4.5)raw=wood*vec3(.471,.379,.333);
 vec3 carving=chisel*vec3(.69,.713,.74)*(.731+.521*natural);
 raw=mix(raw,carving,ornament);
 vec3 gild=mix(vec3(.099,.061,.027),vec3(.463,.267,.094),smoothstep(.182,.648,natural.r));
 raw=mix(raw,gild,metal);
 if(kind>6.5)raw=texture(blocks,(loc.xy+vec2(.533,.121))*.418).rgb*vec3(.876,.92,.936);
 float grain=dot(raw,vec3(.299,.587,.114));
 float wear=smoothstep(.023,.28,grain);
 vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
 vec3 tx=cross(dy,NORMAL),ty=cross(NORMAL,dx);
 float det=dot(tx,dx);
 vec3 slope=sign(det)*(tx*dFdx(grain)+ty*dFdy(grain))/max(.0000001,abs(det));
 float rise=.0017+.0063*ornament+.0003*metal;
 NORMAL=normalize(NORMAL-clamp(slope*rise,vec3(-.52),vec3(.52)));
 float base=1.-smoothstep(.0,.319,loc.y);
 float water=1.-.16*smoothstep(-5.62,-5.34,-10.96-loc.z);
 ALBEDO=raw*COLOR.r*vec3(.923,.842,.743)*water*(1.-.43*base);
 ROUGHNESS=mix(.813-.163*wear,.44+.134*(1.-wear),metal);
 METALLIC=.782*metal;
 SPECULAR=.323+.148*wear;
 AO=.67+.33*wear;
}
