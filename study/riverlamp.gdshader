shader_type spatial;
render_mode unshaded;
varying vec4 state;
varying vec3 local;
varying float phase;
void vertex(){
 local=VERTEX*2.;
 state=INSTANCE_CUSTOM;
 phase=MODEL_MATRIX[3].x*4.11;
}
void fragment(){
 vec3 n=normalize(local);
 float edge=clamp(dot(NORMAL,VIEW),.0,1.);
 float facet=pow(.5+.5*cos(8.*atan(n.z,n.x)),8.);
 float flicker=.91+.061*sin(6.31*TIME+phase)+.029*cos(3.421*TIME-phase);
 vec3 trim=vec3(.162,.073,.016);
 vec3 warm=mix(vec3(.019,.243,.306),vec3(1.,.347,.067),state.r);
 vec3 hot=mix(vec3(.784,1.,.981),vec3(1.,.921,.573),state.r);
 vec3 ash=mix(vec3(.026,.012,.006),vec3(.099,.055,.024),max(.0,n.y));
 float urgent=state.a;
 float glow=max(state.r,state.g);
 warm=mix(warm,vec3(1.,.062,.009),urgent);
 hot=mix(hot,vec3(1.,.27,.036),urgent);
 float aperture=smoothstep(.238,.839,edge+.066*sin(3.18*n.y));
 float source=smoothstep(.82,.977,edge-.064*n.y);
 vec3 body=ash+.12*edge*trim;
 body+=glow*flicker*(warm*(.41+aperture*2.86)+hot*source*1.41);
 body=mix(body,trim*(.56+max(.0,n.y)*1.51),facet*.571);
 body+=state.b*(.43+aperture)*(warm+.33)*1.26;
 ALBEDO=body;
}
