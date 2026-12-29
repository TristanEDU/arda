shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D leaf : source_color,filter_linear_mipmap,repeat_enable;
uniform float open=.0;
uniform float flicker=1.;
uniform float daylight=.5;
varying vec3 panel;
void vertex(){
 panel=VERTEX-vec3(-2.937,1.432,3.021);
}
void fragment(){
 vec2 cut=UV*vec2(.281,.837)+vec2(UV2.y*.351,UV2.y*.287);
 vec3 salts=texture(leaf,cut).rgb;
 vec3 sand=texture(leaf,cut.yx*1.653).rgb;
 float grit=smoothstep(.029,.251,salts.r+.089*sand.r);
 float copper=smoothstep(.01,.14,abs(panel.y-.028)+.036*(.47-grit));
 float rim=1.-smoothstep(.008,.086,min(UV.x,1.-UV.x));
 float edge=min(UV.x,1.-UV.x);
 float v=UV.y;
 float lens=(1.-smoothstep(.03,.43,abs(v-.442)))*smoothstep(-.05,.212,edge);
 float bell=1.-smoothstep(.061,.138,abs(panel.y-.006));
 float warm=clamp(.26+.47*bell+.72*lens+.064*open,.0,1.);
 vec3 glass=mix(vec3(.294,.059,.019),vec3(.98,.532,.138),warm);
 glass=mix(glass,vec3(1.,.804,.439),.44*lens+.174*open);
 float broad=clamp(.17+.73*grit+.397*sand.g,.12,1.08)*(.6+.403*bell);
 // Fitted slivers of amber mica vary in density and darken by the lead.
 vec3 aged=mix(vec3(.612,.235,.105),vec3(1.08,.978,.792),.43*grit+.47*bell+.097);
 glass=glass*aged*(1.-.39*rim-.14*copper);
 glass*=1.-.081*fract(UV2.y*.619);
 float score=abs(sin((.011+cut.y+.028*sin(cut.x*7.)) * 34.));
 glass*=.864+.136*smoothstep(.04,.23,score);
 float height=abs(dot(VIEW,NORMAL));
 float shine=(.73+.159*height-.132*daylight+open*.596)*flicker;
 ALBEDO=vec3(.042,.023,.012)*broad;
 EMISSION=glass*(.132+broad*.917)*shine;
 METALLIC=.07;
 ROUGHNESS=.267+.189*salts.g;
}
