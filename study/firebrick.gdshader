shader_type spatial;
uniform sampler2D brick:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D chips:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D carbon:repeat_enable,filter_linear_mipmap;
uniform vec2 energy=vec2(1.,0.);
varying vec3 world;
varying float shade;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 shade=.858+.145*cos(dot(MODEL_MATRIX[3].yz,vec2(158.73,67.)));
}
void fragment(){
 vec2 p=vec2(-world.z,world.y);
 vec3 relief=texture(brick,p*.961).rgb;
 float fleck=texture(brick,p.yx*.67+.1).r;
 float marks=texture(brick,p*.423+.14).g;
 float charred_film=texture(carbon,p*vec2(1.326,.914)+.33*fleck).r;
 float patches=texture(carbon,p.yx*.619+vec2(.784,.414)).g;
 float flow=texture(carbon,p*vec2(2.842,.749)+.057*patches).g;
 float hood=smoothstep(.41,1.475,world.y+.37*fleck-.691*marks);
 float smudge=.608*hood+.68*smoothstep(.03,.71,marks*(.66+fleck*1.21)+.137*cos(6.*p.x+p.y*1.73));
 float fade=1.-smoothstep(.63,1.293,abs(p.x));
 float ash=(1.-smoothstep(.09,.739,smudge+.29*hood))*shade*fade;
 ALBEDO=mix(vec3(.005,.004,.004),relief*vec3(.156,.133,.113),ash);
 NORMAL_MAP=texture(chips,p*.96).rgb;
 NORMAL_MAP_DEPTH=.77+.36*patches;
 float contact=length(vec2((world.z-energy.y)*.73,world.y-.623));
 float heat=1.-smoothstep(.167,.94,contact);
 float charred=smoothstep(.211,.62,marks*1.13+fleck*.58+hood*.346);
 float reflectance=.62+.382*charred+.278*shade+.19*fleck;
 float deposit=clamp(.483*hood+.233*smudge+.386*charred+.322*patches-.327*flow+.131*shade,.13,1.);
 float soot=clamp(.284+1.91*flow+.702*charred_film-.276*deposit,.15,1.043);
 float climb=smoothstep(.219,.633,world.y)*(1.-smoothstep(.711,1.47,world.y+.451*flow-.302*patches));
 EMISSION=vec3(.052,.009,.002)*energy.x*heat*heat*reflectance*soot;
 ALBEDO*=soot*(1.-deposit*.53);
 ALBEDO+=vec3(.009,.007,.005)*soot*smoothstep(.51,.91,patches)*climb;
 ALBEDO*=.37+.32*charred;
 EMISSION*=.52+.75*smoothstep(.017,.27,marks);
 METALLIC=.02;
 ROUGHNESS=.939;
 SPECULAR=.054;
}
