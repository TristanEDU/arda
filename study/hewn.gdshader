shader_type spatial;
render_mode cull_disabled;

// A little powdered ash settles under the arch. The carved channels
// gather smoke while the raised arrises catch the fire.
uniform sampler2D quarry : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D limestone : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D tooling : hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D fleck : filter_linear_mipmap,repeat_enable;
uniform sampler2D cinder : filter_linear_mipmap,repeat_enable;
uniform sampler2D scroll : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
varying vec3 p;
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
 vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
 vec2 grain=vec2(p.z*.517+p.x*.27+p.y*.118,p.y*.462-p.z*.16+p.x*.471);
 vec2 seam=grain+vec2(COLOR.g*.621,COLOR.b*.073);
 vec3 cut=texture(limestone,seam*1.17).rgb;
 float blemish=texture(fleck,grain*.831+seam*.118).g;
 float burnt=texture(fleck,grain*.317+vec2(.17,.55)).r;
 vec2 chisels=texture(tooling,seam*1.73).rg*2.-1.;
 vec2 pits=texture(tooling,grain.yx*5.49).rg*2.-1.;
 float age=.61*blemish+.18*burnt+.29*cut.g;
 float factor=clamp(.69+.81*age+.56*cut.r,.67,1.57);
 vec3 base=vec3(.211,.184,.151)*factor*(.69+.53*COLOR.r);
 float bevel=smoothstep(.001,.026,UV.x)*smoothstep(.001,.021,UV.y);
 float edge=1.-bevel;
 float carved=COLOR.a;
 if(carved>.5) {
  vec2 band=vec2(.01+.98*UV2.x,.013+.224*(1.-UV2.y));
  vec3 leaves=texture(scroll,band).rgb;
  float shade=dot(leaves,vec3(.25,.55,.2));
  vec2 dp=vec2(.0015,.0);
  vec2 relief=vec2(texture(scroll,band+dp).r-texture(scroll,band-dp).r,
                  texture(scroll,band+dp.yx).r-texture(scroll,band-dp.yx).r);
  vec2 axis=normalize(vec2(cos(3.14159265*(UV2.x-.5)),-sin(3.14159265*(UV2.x-.5))*.602));
  vec2 tangent=relief.x*axis+relief.y*vec2(axis.y,-axis.x);
  n.yz+=vec2(-tangent.y,tangent.x)*1.464;
  base*=.48+1.644*shade;
  base+=leaves*.062;
 }
 float fireline=1.-smoothstep(-4.164,-3.851,p.x);
 float black=texture(cinder,seam*1.273).g;
 float scorch=texture(cinder,seam.yx*.357).r;
 float under=clamp(-n.y*.814+(.79-UV2.y)*.573,0.,1.);
 float smoke=clamp(.741*under+fireline*.432+.99*(.39-age),.0,.88);
 float soot=smoothstep(.159,.764,smoke)*(.7+.13*burnt);
 float behind=1.-smoothstep(1.112,1.329,abs(p.z));
 float jamb=float(carved<.5 && abs(n.z)>.72 && p.y<=1.078);
 float residue=clamp(smoothstep(.22,.96,.67*fireline+.4*jamb+.32*behind+.39*under-.43*scorch+.114*black),0.,1.);
 float smudge=clamp((1.-smoothstep(-4.136,-3.89,p.x))*(.83-.35*blemish)+.04,.0,.8);
 soot=clamp(.576*soot+residue*.81+smudge,.0,.984);
 vec3 tone=mix(base,(.044+.96*black)*vec3(.058,.042,.031),soot);
 tone*=1.-.46*residue;
 if(carved<.5 && n.x>.91 && p.y>1.08)tone=base*(.86-.47*smudge);
 // The mantel catches mineral dust. A slender band of soot, broken
 // by the raised carving, travels up each side of the arch.
 if(p.y>.27){
  vec2 block=vec2(p.z+1.233*p.x,p.y-.591*p.x);
  vec3 hard=texture(quarry,block*2.221+.143*COLOR.gb).rgb;
  float pale=texture(quarry,.61*grain.yx+block*3.8).r;
  float smoke_stain=clamp(1.-1.08*under+.837*black,.02,1.);
  tone*=.623+.876*hard.g+.718*pale;
  tone+=hard*pow(smoke_stain,2.)*(.032+.069*carved);
  if(p.x<-3.92 && carved<.5 && n.x<.93)tone*=.423+.546*hard.g;
 }
 // Powdered ash in the porous hearthstones, strongest against the
 // recess where the rake has left it to cool.
 if(p.y<.265 && p.x>-3.92){
  float powder=.13+.42*scorch+.52*texture(fleck,grain*2.24+seam).g;
  float hot=1.-smoothstep(.62,1.16,abs(p.z));
  float ash=smoothstep(.39,.83,powder+hot*.14+(1.-smoothstep(-3.88,-3.57,p.x))*.22);
  float trail=texture(cinder,vec2(.47*p.z,p.x*2.87+.686*scorch)).r;
  float wide=texture(fleck,vec2(p.x*1.252,p.z*.626)).g;
  float cradle=1.-smoothstep(-3.82,-3.67,p.x+.056*(trail-.5));
  float smut=clamp(cradle*.712+hot*(.28+.57*wide-.364*trail),.02,.963);
  tone*=.61;
  tone=mix(tone,vec3(.11,.097,.085)*(.46+powder),ash*hot*max(n.y,0.));
  tone=mix(tone,vec3(.026,.016,.012)*(.69+scorch),smut);
  tone*=.393+.491*powder;
  float charcoal=texture(cinder,p.zy*2.29+p.xx*.663).r;
  float scratch=texture(fleck,p.zy*2.11-p.xx*.413).g;
  tone*=.526+.81*scratch+.61*charcoal;
  float top=smoothstep(.167,.257,p.y);
  tone*=.577+.38*top;
  if(carved<.174){
   tone=mix(tone,vec3(.047,.041,.033)*(.64+powder),.763*max(n.y,.0)*ash);
   n+=vec3(chisels.x,pits.y,pits.x)*.27;
  }
  if(carved<.174){
   vec2 face=vec2(p.z,p.y+.93*p.x)+.693*COLOR.gb;
   vec3 hard=texture(quarry,face*2.931).rgb;
   float grit=texture(quarry,p.zy*5.783+vec2(-.253,.186)*p.x).g;
   bool mortar=UV2.y<.043;
   float pale=smoothstep(.024,.41,grit*.51+hard.r*.764);
   float vertical=1.-max(n.y,.0);
   float smoke_dust=smoothstep(.08,.587,.523*powder+.344*trail+grit*.248);
   tone*=.123+2.711*hard.g+.232*grit;
   tone+=hard*(.013+.107*vertical)*(.24+.76*smoke_dust);
   tone*=1.-.426*hot*(.32+.87*smut);
   if(mortar)tone=(.009+.033*grit+.043*pale)*vec3(.77,.741,.677)*(.64+.39*powder);
   n+=vec3(pits*.214,chisels.x*.143)*(.47+.69*pale);
  }
  tone*=vec3(.89,.964,1.07);
  tone*=.8+.75*smoothstep(.09,.36,scorch+.16*ash);
 }
 if(carved>.18 && carved<.47){
  tone=mix(vec3(.013,.009,.006),vec3(.179,.157,.135),step(.324,carved))*(.54+scorch+COLOR.g*.63);
 }
 tone*=1.-.221*edge;
 ALBEDO=tone;
 AO=clamp(1.-.38*soot-.166*edge,.35,1.);
 NORMAL=mat3(VIEW_MATRIX)*normalize(n+vec3(chisels.y*.114,chisels.x*.206+pits.x*.172,chisels.y*.221+pits.y*.187));
 ROUGHNESS=clamp(.71+.22*soot+.18*age-.13*edge,.48,.959);
 SPECULAR=.386;
}
