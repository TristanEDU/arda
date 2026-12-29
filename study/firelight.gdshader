shader_type canvas_item;
render_mode unshaded;
uniform sampler2D ember : filter_nearest,repeat_disable;
uniform sampler2D flame : filter_nearest,repeat_disable;
uniform float flux=.5;
void fragment(){
 vec3 a=texture(ember,UV).rgb;
 vec3 b=texture(flame,UV).rgb;
 // Interpolate incident light, leaving the camera and all silhouettes fixed.
 COLOR=vec4(sqrt(mix(a*a,b*b,flux)),1.);
}
