shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;

// Ground enamel in brass cells. Where the edge of a shell feather has
// worn white the underlying wires also catch the lamp and cool window.
uniform sampler2D scale_mark : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D hammer : hint_normal,filter_linear_mipmap,repeat_enable;
varying vec3 p;

void vertex(){
 p=VERTEX;
}

vec3 glass(float tag){
 if(tag<.5)return vec3(.004,.007,.01);
 if(tag<1.5)return vec3(.015,.153,.116);
 if(tag<2.5)return vec3(.033,.113,.174);
 if(tag<3.5)return vec3(.385,.118,.029);
 if(tag<4.5)return vec3(.593,.452,.326);
 if(tag<5.5)return vec3(.784,.488,.155);
 if(tag<6.5)return vec3(.298,.112,.047);
 return vec3(.289,.313,.315);
}

void fragment(){
 vec2 uv=vec2(p.x+.43*p.y+.62*p.z,p.y-.175*p.x+.57*p.z);
 vec2 hammering=texture(hammer,uv*5.3).xy-.5;
 vec3 cloud=texture(scale_mark,uv*4.64).rgb;
 float nick=texture(scale_mark,uv.yx*7.91).r;
 float level=UV2.x;
 float plume=step(9.,UV2.y);
 float tag=floor(UV2.y-10.*plume+.5);
 float metal=step(4.5,tag);
 float edge=min(UV.y,1.-UV.y);
 float aa=min(.15,max(.001,fwidth(edge)));
 float wear=smoothstep(.72,1.,UV.x);
 float rim=plume*(1.-smoothstep(.016,.025+aa,edge));
 float thread=plume*(1.-smoothstep(.006,.012+aa,abs(UV.y-.5)));
 float wire=max(rim,thread*.73);
 float barb=(UV.x*23.-edge*7.)+.21*cloud.g;
 float velvet=plume*sin(6.283*barb)*(1.-smoothstep(.19,.56,fwidth(barb)));
 vec3 n=FRONT_FACING?NORMAL:-NORMAL;
 n=normalize(n+mat3(VIEW_MATRIX)*vec3(hammering,.04*velvet)*(.094+.087*metal));
 float angle=clamp(dot(n,VIEW),.0,1.);
 float border=pow(1.-angle,2.);
 float crazing=.647+.871*cloud.g+.294*nick+.133*velvet;
 float soot=1.-smoothstep(.066,.189,nick+.137*length(hammering));
 vec3 coat=glass(tag)*crazing;
 float blue=step(.5,tag)*(1.-step(2.5,tag));
 coat+=blue*vec3(.026,.21,.122)*(.16+.28*wear+border);
 coat=mix(coat,glass(5.)*(.893+.275*nick),wire);
 coat*=level*(.914+wear*plume*.184);
 coat=mix(coat,vec3(.031,.049,.034),soot*(.171+.334*metal+.271*wire));
 vec3 reflection=reflect(-VIEW,n);
 float glint=pow(max(0.,dot(reflection,normalize(vec3(-.51,.682,.492)))),24.);
 float shine=pow(max(0.,dot(reflection,normalize(vec3(.651,.24,.621)))),41.);
 vec3 crescent=vec3(1.,.778,.423)*glint+vec3(.526,.691,.852)*shine;
 ALBEDO=coat;
 ROUGHNESS=clamp(.31+metal*.106-.112*wire+.111*cloud.r+.183*soot,.182,.578);
 METALLIC=.127+.634*max(wire,metal);
 NORMAL=n;
 SPECULAR=.61;
 EMISSION=coat*vec3(.193,.164,.139)+crescent*(.112+.253*wire+metal*.064)
          +border*vec3(.035,.023,.009);
}
