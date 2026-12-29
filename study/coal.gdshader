shader_type spatial;
// The log and the flame share a clock and the same rising gas. The
// cooler side faces the room. Cracked crust reveals heat in the gaps.
uniform sampler2D bark:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D cut:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler3D heat:filter_linear,repeat_disable;
uniform float time_frames;
uniform float flux=1.;
varying vec3 world;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

vec3 cell(float i){
 return vec3(mod(i,5.),mod(floor(i*.2),5.),floor(i*.04))*.2;
}

void fragment(){
 float ends=step(.9,UV2.y)*(1.-step(1.5,UV2.y));
 float ember=step(1.5,UV2.y)*(1.-step(2.5,UV2.y));
 float grey=step(2.5,UV2.y);
 float timber=1.-step(1.5,UV2.y);
 float seam=UV2.x;
 vec3 face=mat3(INV_VIEW_MATRIX)*NORMAL;
 vec3 pos=(world+face*.031+vec3(4.173,-.983,.0)).zyx/vec3(2.24,1.40,.656);
 vec3 tap=clamp(pos+.5,vec3(.005,.007,.014),vec3(.995,.993,.986))*.2;
 float frame=floor(time_frames);
 float updraft=mix(textureLod(heat,cell(frame)+tap,0.).r,textureLod(heat,cell(mod(frame+1.,125.))+tap,0.).r,fract(time_frames));
 vec3 coal=texture(bark,UV*vec2(1.79,.934)).rgb;
 vec3 dust=texture(bark,world.xz*vec2(1.53,1.11)+world.y*.728).rgb;
 vec3 ring=texture(cut,vec2(.515)+clamp(UV,.0,1.)*.469).rgb;
 float damage=clamp(coal.r-coal.g*1.63,.0,1.);
 float dark=1.-smoothstep(.008,.042,coal.g);
 float broken=smoothstep(.42,.843,seam);
 float grain=mix(coal.g,ring.g*.371,ends);
 grain*=.69+.67*dust.g;
 float height=1.-smoothstep(.349,.767,world.y);
 float burning=1.-smoothstep(.503,1.033,abs(world.z+.028));
 float fresh=clamp(.5*height+updraft*1.161+.316*flux,.01,1.27);
 float inner=clamp(.686+(1.-face.x)*.264+.159*face.y,.4,1.);
 float mass=burning*inner*(.628+.372*height)*(.419+.59*fresh);
 float old=clamp(1.-mass*.717-.141*updraft,.0,1.);
 float grit=smoothstep(.043,.243,dust.g-.061*dark);
 float fire=(.643+.357*sin(TIME*4.17+world.z*16.+.527*cos(TIME*3.44+world.x*20.)));
 float split=(smoothstep(.004,.071,damage)*.691+.412*broken*grit+.241*dark*broken);
 float exposed=(.217+.943*max(fresh-.32,.0))*(.746+.284*fire);
 float hot=timber*mass*split*exposed*1.68;
 float gap=1.-smoothstep(-4.159,-3.861,world.x);
 float skin=clamp(1.17-.62*grit-.37*max(.0,face.y),.23,1.);
 hot+=burning*ember*(.321*seam+.486*seam*dark+.531*damage+.214*grit)*(.582+.297*flux+.191*fire)*skin;
 hot*=1.-.17*ember-.316*ember*(1.-gap);
 hot+=burning*grey*(.201*grit+.184*dark+.384*gap)*seam;
 vec3 cinder=vec3(.641,.623,.605)*min(.36,grain);
 vec3 flakes=vec3(.189,.169,.154)*grit*(.46+.54*old)*(.61+grey*.46);
 vec3 ash=mix(cinder,flakes,.16+.49*grey);
 ALBEDO=vec3(.0028,.0022,.0019)+ash*(.39+.223*old)*(.51+.49*face.y*face.y)*(1.-.518*broken*timber);
 EMISSION=vec3(2.47,.173,.005)*hot+vec3(2.72,.917,.026)*hot*hot*hot;
 float relief=grain-.127*dark+.156*grit;
 vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
 vec3 tx=cross(dy,NORMAL),ty=cross(NORMAL,dx);
 float det=dot(dx,tx);
 vec3 bump=sign(det)*(tx*dFdx(relief)+ty*dFdy(relief))/max(.0000001,abs(det));
 NORMAL=normalize(NORMAL-bump*.00371/(1.+.007*length(bump)));
 AO=clamp(.92-.42*broken*timber,.26,1.);
 ROUGHNESS=.886;
 SPECULAR=.229;
}
