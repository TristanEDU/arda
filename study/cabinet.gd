extends RefCounted

# A joiner's cabinet is built from the back of the east shelf. Dimensions
# are metres in a local frame, facing towards the rest of the room.
const ORIGIN=Vector3(4.269,1.148,1.236)
const FRAME=Basis(Vector3.BACK,Vector3.UP,Vector3.LEFT)
const HEART=Vector3(0,.65,.139)
const HORN=Vector3(-.817,.947,.053)
const BIRD=Vector3(.761,.911,.078)
const FIRE=Vector3(-.747,0.,-.041)
const POWER=Vector3(.751,0.,.029)
var controls=[]
var r
var dark
var oak
var worn
var rim
var metal
var copper
var cloth
var enamel
var grey
var ivory
var fire
var lantern
var needles=[]
var actual=[-1.,-1.]
var target=[-1.,-1.]
var hot=false
var ticks=0
var previous=-1.

func pt(p):
 return ORIGIN+FRAME*p

func piece(m,p,d,kind="box",angle=0.):
 var a=r.put(m,pt(p),d,kind)
 a.basis=FRAME*Basis(Vector3.BACK,angle)*Basis.from_scale(d)
 return a

func strut(m,a,b,diameter):
 return r.beam(m,pt(a),pt(b),diameter)

func disc(m,p,radius,h,axis=Vector3.UP,kind="rod"):
 var node=r.put(m,pt(p),Vector3(radius*2,h,radius*2),kind)
 node.quaternion=Quaternion(Vector3.UP,FRAME*axis)
 return node

func build(room,inventory):
 r=room
 var n=inventory
 dark=r.dark
 oak=r.oak
 worn=r.mat("995238","wood_table_001")
 metal=r.worked("c68d51",.642)
 copper=r.worked("aa6040",.926)
 rim=r.worked("f6c475",.636)
 cloth=r.mat("416361","brown_leather")
 grey=r.worked("c5c5b6",.419)
 ivory=r.mat("eecc8e","brown_leather",.056)
 enamel=r.mat("224e45","quatrefoil_jacquard_fabric",.052)
 frame()
 dial()
 horn()
 tower()
 finch()
 oil_lamp()
 var lamp=r.light(preload("res://bower.gd").LIGHT,"ffddad",2.805,.86)
 lamp.omni_attenuation=.841
 r.light(pt(Vector3(.789,.425,.353)),"ffc256",1.351,.402)
 controls.append(n.add(pt(HORN),"Hunting horn   ·   System audio","audio",.251))
 controls.append(n.add(pt(FIRE+Vector3.UP*.314),"Beacon   ·   Network","network",.235))
 controls.append(n.add(pt(BIRD),"Messenger   ·   Bluetooth","bluetooth",.238))
 controls.append(n.add(pt(HEART),"Tree of hours   ·   System monitor","monitor",.413))
 controls.append(n.add(pt(POWER+Vector3.UP*.291),"Lamp   ·   Power","power",.242))

func padding(inset):
 var linen=ShaderMaterial.new()
 linen.shader=preload("res://chasing.gdshader")
 linen.set_shader_parameter("backing",preload("res://brown_leather.jpg"))
 linen.set_shader_parameter("hammered",preload("res://quatrefoil_jacquard_fabric_normal.jpg"))
 linen.set_shader_parameter("gilt",preload("res://lintel.png"))
 linen.set_shader_parameter("insert",inset)
 return linen

func frame():
 var green=padding(true)
 var backing=padding(false)
 # Dark back panel sits in front of the existing shelf. Dowels and consoles
 # connect the projecting desk to the uprights behind the chest.
 piece(dark,Vector3(0,.635,-.362),Vector3(2.15,1.377,.06))
 for j in 17:
  piece(worn if j%5==1 else oak,Vector3((j-8)*.123,.637,-.319),Vector3(.121,1.366,.038))
 piece(green,Vector3(0,.632,-.283),Vector3(.828,1.286,.043))
 for side in [-1,1]:
  for level in [.295,.939]:
   var p=Vector3(side*.744,level,-.289)
   piece(backing,p,Vector3(.572,.569,.054))
   for s in [-1,1]:
    piece(metal,p+Vector3(.254*s,0,.03),Vector3(.006,.486,.009))
    piece(metal,p+Vector3(0,.257*s,.03),Vector3(.476,.006,.009))
   piece(copper,p+Vector3(0,0,.034),Vector3(.342,.342,.016),"box",PI*.25)
   piece(green,p+Vector3(0,0,.046),Vector3(.333,.333,.016),"box",PI*.25)
  for u in [.427,1.049]:
   var xx=u*side
   piece(dark,Vector3(xx,.631,-.065),Vector3(.061,1.309,.564))
 for offset in [-.088,1.305]:
  piece(oak,Vector3(0,offset,-.043),Vector3(2.305,.094,.657))
 var fitted=preload("res://carven.gd").new().build(r,"res://housing.oak",null,Transform3D(FRAME,ORIGIN))
 if !fitted:
  push_warning("Instrument cabinet without its carved case")
  for side in [-1,1]:
   piece(oak,Vector3(side*.738,.621,-.031),Vector3(.628,.066,.591))
   for u in [.427,1.049]:
    disc(worn,Vector3(u*side,.638,.229),.048,1.326)
 for i in range(-2,3):
  var p=Vector3(i*.092,1.376,.195)
  disc(copper,p,.033,.051)
  piece(metal,p+Vector3.UP*(.07-absf(i)*.01),Vector3(.051,.113-absf(i)*.026,.057),"orb")

func letter(p,text,size,tint):
 var label=Label3D.new()
 label.font=preload("res://Cinzel.ttf")
 label.font_size=51
 label.text=text
 label.position=pt(p)
 label.basis=FRAME
 label.pixel_size=size/50.
 label.modulate=Color(tint)
 label.outline_modulate=Color("24150c")
 label.outline_size=8
 r.add_child(label)
 return label

func dial():
 for side in [-1.,1.]:
  var q=HEART+Vector3(.178*side,-.308,-.103)
  piece(worn,q+Vector3.DOWN*.144,Vector3(.066,.315,.177))
  disc(copper,q+Vector3.DOWN*.255,.073,.074)
  disc(metal,q+Vector3.DOWN*.198,.062,.031)
  piece(rim,q+Vector3.DOWN*.092+Vector3.BACK*.094,Vector3(.017,.269,.018))
  var p=HEART+Vector3(side*.168,.314,-.107)
  strut(worn,p,p+Vector3(.208*side,.263,-.117),.05)
  strut(metal,p,p+Vector3(.108*side,.269,-.033),.019)
 disc(dark,HEART-Vector3.BACK*.102,.384,.19,Vector3.BACK)
 disc(metal,HEART-Vector3.BACK*.009,.397,.025,Vector3.BACK)
 disc(rim,HEART,.399,.086,Vector3.BACK,"ring").scale=Vector3(.397,.135,.397)
 var g=SurfaceTool.new()
 g.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in 96:
  for side in [0,2,1]:
   var a=(j+side-1)*TAU/96.
   var v=Vector2(cos(a),sin(a)) if side else Vector2.ZERO
   g.set_uv(Vector2(.5,.5)+Vector2(v.x,-v.y)*.49)
   g.set_normal(FRAME.z)
   g.add_vertex(pt(HEART+Vector3(v.x*.391,v.y*.391,.007)))
 g.generate_tangents()
 var face=MeshInstance3D.new()
 face.mesh=g.commit()
 var dial_mat=r.mat("fff4e3","",.0,.31).duplicate()
 dial_mat.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
 dial_mat.albedo_texture=preload("res://ash_tree.png")
 dial_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 dial_mat.emission_enabled=true
 dial_mat.emission=Color("fef2ce")
 dial_mat.emission_energy_multiplier=.243
 dial_mat.emission_texture=dial_mat.albedo_texture
 dial_mat.roughness=.682
 dial_mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 face.material_override=dial_mat
 r.add_child(face)
 for i in 2:
  var sign_y=1.-2.*i
  var color="ffc66f" if !i else "88eee7"
  var ink=r.mat(color,"",.32,.53)
  for k in 41:
   var arc=(k/20.-1.)*.953
   var v=Vector3(sin(arc),cos(arc)*sign_y,0)
   # Sink the graduations into the dial face, 7 mm above its backing.
   var root=HEART+Vector3.BACK*.00771
   strut(ink,root+v*(.285 if k%4==0 else .302),root+v*.319,.005 if k%4==0 else .0027)
   if k%10==0:letter(root+Vector3.BACK*.004+v*.253,str(roundi(k*2.5)),.025,color)
  var word=HEART+Vector3(-.153+float(i)*.306,.033*sign_y,.012)
  piece(copper,word,Vector3(.126,.063,.011))
  piece(dark,word+Vector3.BACK*.007,Vector3(.118,.054,.006))
  letter(word+Vector3.BACK*.012,"CPU" if !i else "RAM",.0351,color)
  var pivot=Node3D.new()
  pivot.position=pt(HEART+Vector3.BACK*(.033+i*.018))
  pivot.basis=FRAME
  r.add_child(pivot)
  needles.append(pivot)
  for segment in [[0.,.132,.009,.351,.009],[0.,.254,.018,.049,.017],[0.,.03,.024,.032,.018]]:
   var part=r.put(ink,Vector3(segment[0],segment[1],0),Vector3(segment[2],segment[3],segment[4]),"orb" if segment[4]>.01 else "box")
   part.reparent(pivot,false)
  pivot.hide()
 disc(metal,HEART+Vector3.BACK*.043,.043,.083,Vector3.BACK)
 disc(rim,HEART+Vector3.BACK*.086,.037,.01,Vector3.BACK)
 piece(enamel,HEART+Vector3.BACK*.097,Vector3(.05,.05,.022),"orb")
 var crown=HEART+Vector3.UP*.414
 disc(copper,crown,.072,.048)
 piece(rim,crown+Vector3.UP*.042,Vector3(.075,.07,.07),"orb")
 disc(copper,crown+Vector3.UP*.085,.024,.051)
 disc(rim,crown+Vector3.UP*.084,.028,.009)
 disc(metal,crown+Vector3.UP*.106,.047,.028)
 var stone=piece(enamel,crown+Vector3.UP*.14,Vector3(.039,.067,.028),"orb")
 stone.rotation.x=.2
 strut(rim,HEART-Vector3.UP*.389,HEART-Vector3.UP*.56,.019)
 var bottom=HEART+Vector3.DOWN*.523
 disc(copper,bottom,.053,.076)
 piece(rim,bottom,Vector3(.136,.031,.053))
 piece(enamel,bottom+Vector3.UP*.063,Vector3(.062,.073,.061),"orb")

func curl(a):
 return HORN+Vector3(-.204+.452*a,-.009+.489*pow(a-.36,2.)-.051,-.13+.225*a*a)

func bore(a):
 return .018+.041*a+.053*pow(a,5.)

func horn():
 # Tapered, swept interior and exterior share a rolled lip.
 var tube=SurfaceTool.new()
 tube.begin(Mesh.PRIMITIVE_TRIANGLES)
 for interior in 2:
  var first=interior*33*33
  for step in 33:
   var a=step/32.
   var tangent=(curl(a+.0001)-curl(a-.0001)).normalized()
   var b=Vector3.BACK.cross(tangent).normalized()
   var c=tangent.cross(b)
   var radius=bore(a)-interior*.006
   for j in 33:
    var v=b*cos(TAU*j/32.)+c*sin(TAU*j/32.)
    tube.set_uv(Vector2(a,j/32.))
    tube.set_normal(FRAME*v*(1.-interior*2))
    tube.add_vertex(pt(curl(a)+v*radius))
    if j and step:
     var i=first+step*33+j
     for k in ([0,1,33,33,1,34] if interior else [0,33,1,33,34,1]):tube.add_index(i-k)
 tube.generate_tangents()
 var bell=MeshInstance3D.new()
 bell.mesh=tube.commit()
 var chase=ShaderMaterial.new()
 chase.shader=preload("res://mouthpiece.gdshader")
 chase.set_shader_parameter("scroll",preload("res://swallows.png"))
 chase.set_shader_parameter("pits",preload("res://brown_leather_normal.jpg"))
 chase.set_shader_parameter("metal",preload("res://medieval_blocks_03.jpg"))
 bell.material_override=chase
 r.add_child(bell)
 for a in [.0,.039,.18,.411,.46,.662,.709,.82,.874,.967,1.]:
  var w=.009 if a<.94 else .014
  var normal=(curl(a+.0001)-curl(a-.0001)).normalized()
  var size=bore(a)
  var bead=r.put(rim,pt(curl(a)),Vector3(size,w/.07,size),"ring")
  bead.quaternion=Quaternion(Vector3.UP,FRAME*normal)
 for a in [.213,.547,.726]:
  var base=curl(a)
  strut(metal,base,Vector3(base.x,.652,base.z),.018)
 for j in 2:
  var pos=curl(.19)
  for k in range(1,15):
   var a=k/14.
   var point=curl(.19).lerp(curl(.811),a)+Vector3(.0,-.103-.023*j,.116)*sin(a*PI)
   strut(cloth if j else worn,pos,point,.015)
   pos=point

func finch():
 # The bird is a self-contained assembly. Its own screw foot lands on the
 # shelf at .654. The hot spot and key remain at their original positions.
 var enamelwork=ShaderMaterial.new()
 enamelwork.shader=preload("res://champleve.gdshader")
 enamelwork.set_shader_parameter("scale_mark",preload("res://medieval_blocks_03.jpg"))
 enamelwork.set_shader_parameter("hammer",preload("res://brown_leather_normal.jpg"))
 if preload("res://carven.gd").new().build(r,"res://wren.oak",enamelwork,Transform3D(FRAME,pt(BIRD))):
  return
 # A little enameled mechanical bird rests above the key it carries.
 var base=BIRD+Vector3.DOWN*.238
 disc(metal,base,.146,.047)
 disc(dark,base+Vector3.UP*.025,.117,.033)
 disc(rim,base+Vector3.UP*.052,.092,.026)
 strut(copper,base,base+Vector3.UP*.103,.046)
 strut(rim,base+Vector3(-.048,.091,0),base+Vector3(.084,.091,0),.032)
 for s in [-1.,1.]:
  strut(rim,BIRD+Vector3(.036*s,-.141,0),BIRD+Vector3(.039*s,-.06,0),.012)
  for i in 3:
   strut(rim,BIRD+Vector3(.036*s+.012*i,-.126,-.017),BIRD+Vector3(.036*s+.012*i,-.151,.018),.008)
 piece(ivory,BIRD,Vector3(.266,.17,.134),"bead",-.412)
 var head=BIRD+Vector3(-.106,.08,.005)
 piece(ivory,head,Vector3(.125,.135,.109),"bead")
 piece(rim,head+Vector3(-.069,-.015,.009),Vector3(.101,.026,.042),"orb",.15)
 for s in [-1.,1.]:
  piece(metal,head+Vector3(-.022,.018,.048*s),Vector3.ONE*.025,"orb")
  piece(dark,head+Vector3(-.022,.018,.055*s),Vector3.ONE*.018,"orb")
  var root=BIRD+Vector3(0,.008,.042*s)
  for k in 11:
   var angle=.19+.09*k
   var end=root+Vector3(.245*cos(angle),.27*sin(angle),s*.112)
   var feather=piece(grey if k%3 else metal,(end+root)*.5,Vector3(.271,.041,.018),"orb",angle)
   feather.rotate_object_local(Vector3.UP,-.41*s)
  piece(enamel,root+Vector3(.054,.033,.034*s),Vector3(.16,.131,.051),"bead",.578)
  for j in 6:
   var p=root+Vector3(.036+.044*cos(j*.389),.021+.062*sin(j*.389),.057*s)
   piece(rim,p,Vector3(.056,.009,.011),"orb",.08+j*.201)
 for j in 4:
  piece(metal if j%2 else ivory,BIRD+Vector3(.172,-.051-.012*j,.011),Vector3(.216,.029,.029),"orb",-.069-.131*j)
 var ring=head+Vector3(-.098,-.048,.008)
 var loop=piece(rim,ring,Vector3(.032,.069,.032),"ring")
 loop.rotate_object_local(Vector3.RIGHT,PI*.5)
 strut(metal,ring-Vector3.UP*.035,ring-Vector3.UP*.128,.012)
 for z in [.09,.102,.123]:
  piece(rim,ring+Vector3(-.014,-z,0),Vector3(.038,.009,.009))

func tower():
 var stone=r.mat("b49f83","medieval_blocks_03")
 for level in [[.029,.152,.058],[.065,.126,.019],[.099,.108,.058],[.186,.087,.116],[.257,.095,.033],[.295,.106,.041],[.326,.129,.024],[.351,.131,.028]]:
  disc(stone if level[2]>.028 else copper,FIRE+Vector3.UP*level[0],level[1],level[2])
 for i in 10:
  var vec=Vector3(sin(TAU*i/10.),0,cos(TAU*i/10.))
  strut(rim,FIRE+Vector3.UP*.089+vec*.093,FIRE+Vector3.UP*.318+vec*.095,.013)
  strut(metal,FIRE+Vector3.UP*.353+vec*.113,FIRE+Vector3.UP*.433+vec*.134,.023)
  piece(copper,FIRE+Vector3.UP*.43+vec*.131,Vector3.ONE*.029,"orb")
 fire=r.mat("7bc0b2","",.021,.423).duplicate()
 # The little lancets share the same material as the beacon itself.
 for k in 10:
  var a=TAU*(k+.5)/10.
  var facing=Vector3(sin(a),0,cos(a))
  var p=FIRE+facing*.087+Vector3.UP*.174
  piece(fire,p,Vector3(.024,.069,.009)).rotate_object_local(Vector3.UP,a)
  piece(fire,p+Vector3.UP*.034,Vector3(.023,.031,.008),"orb").rotate_object_local(Vector3.UP,a)
 var heart=FIRE+Vector3.UP*.434
 piece(fire,heart,Vector3(.184,.196,.184),"bead")
 disc(rim,heart,.092,.083,Vector3.UP,"ring").scale=Vector3(.094,.072,.094)
 disc(metal,heart+Vector3.UP*.081,.047,.018)
 disc(rim,heart+Vector3.UP*.096,.014,.026)

func oil_lamp():
 for turn in [[.03,.153,.061],[.071,.117,.029],[.095,.163,.031],[.408,.168,.024],[.441,.137,.047],[.487,.103,.053],[.511,.056,.011]]:
  disc(metal if turn[2]>.031 else rim,POWER+Vector3.UP*turn[0],turn[1],turn[2])
 lantern=ShaderMaterial.new()
 lantern.shader=preload("res://opal.gdshader")
 lantern.set_shader_parameter("veins",preload("res://quarry.png"))
 lantern.set_shader_parameter("pitting",preload("res://brown_leather_normal.jpg"))
 lantern.set_shader_parameter("flame",.714)
 disc(lantern,POWER+Vector3.UP*.251,.123,.293)
 for i in 8:
  var theta=TAU*i/8.
  var v=Vector3(sin(theta),0,cos(theta))*.138
  strut(copper,POWER+v+Vector3.UP*.096,POWER+v+Vector3.UP*.42,.016)
  for side in [-1.,1.]:
   var sign_y=.25+side*.105
   var u=Vector3(sin(theta+.39),0,cos(theta+.39))*.138
   strut(rim,POWER+u+Vector3.UP*sign_y,POWER+v+Vector3.UP*(sign_y-.06*side),.01)
   strut(rim,POWER+u+Vector3.UP*sign_y,POWER+v.rotated(Vector3.UP,.785)+Vector3.UP*(sign_y-.06*side),.01)
  piece(dark,POWER+v*.985+Vector3.UP*.444,Vector3(.023,.033,.023),"orb")
 var loop=piece(metal,POWER+Vector3.UP*.551,Vector3(.048,.107,.048),"ring")
 loop.rotate_object_local(Vector3.RIGHT,PI*.5)

func read(data):
 var charge=data[3].to_int()
 var link=data[5]=="1"
 var status="Link up" if link else "Link down"
 fire.emission_energy_multiplier=1.47 if link else .027
 lantern.set_shader_parameter("failing",charge>=0 and charge<20)
 lantern.set_shader_parameter("flame",lerpf(.223,1.53,.01*clampf(charge,0,100)) if charge>=0 else .163)
 r.targets[controls[1]][1]="Beacon   ·   Network   ·   "+status
 var text="Tree of hours   ·   System monitor"
 for i in 2:
  var value=data[1+i].to_int()
  target[i]=clampf(value,-1.,100.)
  needles[i].visible=value>=0
  if value<0:
   actual[i]=-1.
   continue
  if actual[i]<0:actual[i]=value
  text+=("   ·   CPU " if !i else "   ·   RAM ")+str(value)+"%"
 r.targets[controls[3]][1]=text
 r.targets[controls[4]][1]="Lamp   ·   Power"+("   ·   "+str(charge)+"%" if charge>=0 else "")

func animate(time):
 var delta=clampf(time-previous,.0,.167)
 previous=time
 for i in 2:
  if target[i]<0:continue
  actual[i]=lerpf(actual[i],target[i],1.-exp(-5.*delta))
  var arc=(actual[i]*.02-1.)*.953
  needles[i].basis=FRAME*Basis(Vector3.BACK,PI+arc if i else -arc)
 if !r.desktop or time*10.<ticks:return
 ticks=time*10.+4.
 var dial_pos=pt(HEART)
 var close=r.cam.position.distance_to(dial_pos)<(2.96 if hot else 2.74)
 var seen=close and r.cam.position.y<2.55 and !r.spy.visible and r.in_frame(dial_pos)
 if seen!=hot:
  hot=seen
  print("WESTLANDS_DIAL ",int(seen))
