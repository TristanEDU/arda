shader_type spatial;
render_mode unshaded,depth_draw_never,cull_disabled,fog_disabled;

// Match the native terminal's bottom-right cover placement, ink wash
// and underlying pine. This surface contains no window content.
uniform sampler2D paper: source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec2 extent;
void fragment(){
 vec2 dims=vec2(textureSize(paper,0));
 vec2 cover=extent/dims;
 vec2 fit=cover/max(cover.x,cover.y);
 vec2 pos=1.-(1.-((UV-.5)*(1.+4./extent)+.5))*fit;
 vec3 illustration=texture(paper,pos).rgb;
 vec3 pine=vec3(.0036765,.0097212,.01096);
 // Draw once after the room's indirect light. Keep the ink steady
 // when a bright sky or candle is reflected off the surrounding rails.
 ALBEDO=mix(pine,illustration,.52);
 ALPHA=1.;
}
