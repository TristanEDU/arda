shader_type spatial;
render_mode cull_disabled;
uniform sampler2D matrix_set : filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D tooth : hint_normal,filter_linear_mipmap,repeat_enable;
uniform vec3 wax : source_color=vec3(.59,.13,.078);
uniform vec2 stamp=vec2(.13,.175);
uniform float more=.0;
varying vec3 world;

void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 // The punches take impressions with different edges in the same wax.
 vec2 step_size=vec2(.00067,.00092);
 vec2 st=stamp+(UV-.5)*vec2(.222,.296);
 float relief=texture(matrix_set,st).r;
 float x=texture(matrix_set,st-step_size*vec2(1.,0.)).r-texture(matrix_set,st+step_size*vec2(1.,0.)).r;
 float z=texture(matrix_set,st-step_size*vec2(0.,1.)).r-texture(matrix_set,st+step_size*vec2(0.,1.)).r;
 float rim=smoothstep(.471,.523,length(UV-.5));
 vec2 grain=texture(tooth,world.xz*18.).rg*2.-1.;
 vec2 cut=vec2(x,z)*(1.-rim);
 vec3 perturb=mat3(VIEW_MATRIX)*vec3(cut.x*1.062+grain.x*.146,.0,cut.y*1.062+grain.y*.146);
 vec3 n=normalize((FRONT_FACING?NORMAL:-NORMAL)+perturb);
 NORMAL=n;
 float ridges=smoothstep(.29,.71,relief)*(1.-rim);
 vec3 base=wax*(.56+rim*.47+relief*1.06+grain.x*.085);
 vec3 burnish=mix(wax*2.05,vec3(.794,.45,.166),.532+more*.37);
 vec3 face=mix(base,burnish,ridges*.81);
 ALBEDO=face;
 ROUGHNESS=.389-ridges*.137+rim*.086+grain.y*.13;
 METALLIC=.112+.25*ridges;
 SPECULAR=.646;
 CLEARCOAT=.378;
 CLEARCOAT_ROUGHNESS=.212;
 // Deep inside the drawer the polished edge catches the low reading lamp.
 vec3 bounce=normalize(mat3(VIEW_MATRIX)*vec3(-.62,.874,-.29));
 float flash=pow(max(.0,dot(bounce,reflect(-VIEW,n))),17.);
 EMISSION=face*(.154+.32*ridges+more*.234)+vec3(1.,.59,.27)*(.145+.16*ridges)*flash;
}
