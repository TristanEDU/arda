shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, world_vertex_coords;
uniform float sun=1.;
uniform float rain=0.;
uniform float wind=.0;
varying float brightness;
void vertex(){
 vec3 head=MODEL_MATRIX[3].xyz;
 float seed=fract(sin(head.x*93.51+head.z*16.91)*795.3);
 float h=mod(head.y-TIME*(8.83+seed*2.2),11.);
 float slope=.039+.112*wind+.041*wind*sin(TIME*.62+head.z*.059);
 head.y=h;
 head.x+=(11.-h)*slope+(.069+.197*wind)*cos(TIME*1.2+head.z*.55);
 vec3 fall=normalize(vec3(slope,-1.,.027*wind));
 vec3 eye=head-CAMERA_POSITION_WORLD;
 float distance_here=length(eye);
 vec3 sideways=normalize(cross(fall,eye));
 float size=length(MODEL_MATRIX[1].xyz)*smoothstep(.065,1.08,distance_here);
 // Each streak lies along its own velocity and keeps its small
 // diameter when seen from the two sides of the balcony.
 VERTEX=head+(sideways*(UV.x-.5)*.0064+fall*(UV.y-.5)*(.093+.063*seed))*size;
 brightness=(.29+.68*seed)*smoothstep(.0,.18,h)*smoothstep(.24,.85,distance_here);
}
void fragment(){
 float fade=smoothstep(.0,.33,UV.y)*smoothstep(.0,.41,1.-UV.y);
 ALBEDO=mix(vec3(.137,.202,.295),vec3(.73,.815,.91),sun);
 ALPHA=brightness*fade*rain*.341;
}
