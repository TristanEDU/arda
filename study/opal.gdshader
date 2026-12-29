shader_type spatial;

// An oil flame seen through two layers of clouded stone. Keep the edge
// dark where the short ray through a hollow sphere crosses more glass.
uniform sampler2D veins : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D pitting : hint_normal, repeat_enable, filter_linear_mipmap;
uniform float flame = 1.;
uniform bool failing = false;
varying vec3 stone;

void vertex() {
 stone=VERTEX * 2.;
}

void fragment(){
 float facing=clamp(dot(NORMAL,VIEW),.0,1.);
 vec2 p=vec2(.61*stone.z+.72*stone.x+.318*stone.y,stone.y-.151*stone.z+.237*stone.x);
 vec2 pits=texture(pitting,.287*p+.34).rg-.5;
 float cloud=texture(veins,.354*p+.117).r;
 float vein=texture(veins,.742*p.yx+.096*pits+.595).g;
 float shell=clamp(.43+.57*facing-.19*smoothstep(.15,.34,cloud)-.19*length(pits),.09,1.);
 float depth=abs(stone.y+.076);
 float shade=1.-smoothstep(.325,.891,depth);
 float seam=abs(stone.y+.31-.139*stone.z-.097*vein-.073*cloud);
 float seam_light=1.-smoothstep(.002,.01+fwidth(seam),seam);
 float center=pow(facing,4.)*exp(-8.3*depth*depth);
 float glow=shell*mix(.42,1.,shade)*(.679+.758*center+.125*vein);
 float wick=clamp(.844*center+.25*shell,.0,1.);
 vec3 honey=mix(vec3(.437,.097,.009),vec3(1.,.483,.093),glow);
 vec3 hue=mix(honey,vec3(1.,.804,.423),wick*.615);
 vec3 nick=vec3(.63,.35,.131);
 ALBEDO=nick*(.078+.065*cloud+.024*seam_light);
 NORMAL=normalize(NORMAL+.063*mat3(VIEW_MATRIX)*vec3(pits,pits.y));
 if(failing)hue*=vec3(1.,.369,.151);
 EMISSION=hue*glow*(.31+.297*flame)*(.89+.071*seam_light);
 ROUGHNESS=.242+.156*cloud+.105*length(pits);
 METALLIC=.067;
 SPECULAR=.493;
}
