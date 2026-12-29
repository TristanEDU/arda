shader_type spatial;
render_mode cull_disabled;
uniform sampler2D timber:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D charcoal:source_color,filter_linear_mipmap_anisotropic,repeat_disable;

void fragment(){
 // These are spent crumbs of fuel. Remove every live fissure in the
 // billet atlas. Sawn faces, dark bark and curling birch share a cut.
 float finish=UV2.y;
 float light=UV2.x;
 vec2 tile=finish<1.5?vec2(0.):finish<2.5?vec2(.5,.0):vec2(.0,.5);
 vec3 wood=texture(timber,tile+.021+UV*.458).rgb;
 vec3 coal=texture(charcoal,.057+.89*UV).rgb;
 float burn=dot(coal,vec3(.0,.74,.26));
 vec3 clinker=vec3(.679,.632,.592)*clamp(burn*burn*2.96,.004,.084);
 vec3 chalk=vec3(.216,.198,.173)*(.69+burn*3.61);
 if(!FRONT_FACING)NORMAL=-NORMAL;
 float up=dot(NORMAL,mat3(VIEW_MATRIX)*vec3(.0,1.,.0));
 ALBEDO=(finish<.5?clinker:(finish<3.5?wood:chalk))*light;
 ROUGHNESS=clamp(.861+burn*.223,.75,.98);
 SPECULAR=finish<.5?.196:.271;
 AO=.79+.21*max(.0,up);
}
