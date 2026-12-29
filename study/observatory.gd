extends RefCounted
# The timepiece always keeps local civil time, even during a lighting study.
# Its face, pinion and two hands are independent pieces.
const CENTER=Vector3(4.772,4.607,.351)
const EYE=Vector3(4.452,4.584,1.119)
const TABLE=Vector3(4.915,4.157,.673)
const AXIS=Vector3(.889,.305,.352)
var world
var brass
var aged
var wood
var ink
var copper
var bronze
var hands=[]
var old_time=-1
var clock
var facing=Vector3.BACK
var rising=Vector3(.236,.9717,0.).normalized()
var normal=facing.cross(rising)
var chart
var brightness
var daylight_lamp
var shade
var maker

func build(r):
 world=r
 brass=r.worked("f4c378",.65)
 aged=r.worked("be8852",.89)
 copper=r.worked("b66d40",.631)
 bronze=r.worked("65513b",.72)
 wood=r.dark
 ink=r.mat("332a24","brown_leather")
 maker=preload("res://dressing.gd").new()
 maker.room=r
 maker.wood=wood
 maker.trim=aged
 maker.paper=r.mat("e2cc9e","wood_table_001",.018)
 maker.leather=[ink,r.mat("753f27","brown_leather"),r.mat("276253","brown_leather")]
 worktop()
 wheel()
 telescope()
 painted_glass()
 eastlight()
 glow(.8)
 tick(true)

func worktop():
 var r=world
 for x in [-1.,1.]:
  for z in [-1.,1.]:
   var p=TABLE+Vector3(.292*x,-.918,.692*z)
   r.put(wood,p+Vector3.UP*.447,Vector3(.131,.894,.131),"rod")
   for key in [[.048,.188,.093],[.123,.146,.044],[.174,.177,.033],[.533,.119,.048],[.636,.156,.104],[.721,.151,.033],[.824,.185,.179]]:
    r.put(aged if key[2]<.04 else r.oak,p+Vector3.UP*key[0],Vector3(key[1],key[2],key[1]),"rod")
   r.beam(wood,p+Vector3.UP*.549,p+Vector3(-x*.184,.823,0),.075)
  r.put(r.oak,TABLE+Vector3(.303*x,-.152,.0),Vector3(.124,.149,1.517))
  for j in 3:
   var p=TABLE+Vector3(.369*x,-.129,-.434+j*.434)
   r.put(wood,p,Vector3(.022,.132,.419))
   r.put(aged,p+Vector3.RIGHT*.017*x,Vector3(.034,.037,.107),"orb")
 r.put(wood,TABLE-Vector3.UP*.043,Vector3(.843,.096,1.714))
 r.put(aged,TABLE-Vector3.UP*.056,Vector3(.859,.012,1.714))
 r.put(r.oak,TABLE+Vector3.UP*.017,Vector3(.863,.029,1.736))
 r.put(ink,TABLE+Vector3.UP*.035,Vector3(.76,.008,1.643))
 for side in [-1,1]:
  r.put(aged,TABLE+Vector3(.358*side,.04,0),Vector3(.005,.003,1.602))
  r.put(aged,TABLE+Vector3(.0,.04,side*.791),Vector3(.712,.003,.006))
 maker.scroll(Vector3(4.941,4.236,.877),-.372)
 maker.scroll(Vector3(4.915,4.237,.759),-.381)
 maker.prop("brass_goblets",Vector3(5.153,4.197,.046),.163,.69)
 maker.prop("antique_ceramic_vase_01",Vector3(5.073,4.197,1.442),.224,-.613)
 r.candle(Vector3(4.609,4.198,-.041),.252)
 r.light(Vector3(4.346,4.789,.123),"ffce8a",1.74,.368)

func disc(m,d,radius,height,kind="rod"):
 var dims=Vector3(radius*2.,height,radius*2.)
 if kind=="ring":dims=Vector3(radius,height,radius)
 var o=world.put(m,CENTER+normal*d,dims,kind)
 o.quaternion=Quaternion(Vector3.UP,normal)
 return o

func radial(phi):
 return facing*sin(phi)+rising*cos(phi)

func wheel():
 var r=world
 disc(wood,-.062,.405,.098)
 disc(copper,-.02,.41,.019)
 disc(aged,-.005,.397,.019)
 disc(brass,.007,.384,.156,"ring")
 disc(bronze,.002,.403,.274,"ring")
 var g=SurfaceTool.new()
 g.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in 96:
  for a in [0,2,1]:
   var phi=(j+(a-1))*TAU/96.
   var uv=Vector2(sin(phi),-cos(phi))*.494 if a else Vector2.ZERO
   var pos=radial(phi)*.385 if a else Vector3.ZERO
   g.set_uv(Vector2(.5,.5)+uv)
   g.set_normal(normal)
   g.add_vertex(pos+CENTER+normal*.006)
 g.generate_tangents()
 clock=MeshInstance3D.new()
 clock.mesh=g.commit()
 chart=ShaderMaterial.new()
 chart.shader=preload("res://celestial.gdshader")
 chart.set_shader_parameter("sky",preload("res://astrolabe.png"))
 clock.material_override=chart
 r.add_child(clock)
 var axes=Basis(facing,rising,normal)
 for i in 60:
  var a=TAU*i/60.
  var arm=radial(a)
  var root=CENTER+normal*.012
  var strong=i%5==0
  r.beam(brass if strong else aged,root+arm*(.361 if strong else .372),root+arm*.384,.009 if strong else .004)
  if !strong:continue
  var mark=Label3D.new()
  mark.position=root+arm*.339+normal*.002
  mark.basis=axes
  mark.text=["XII","I","II","III","IV","V","VI","VII","VIII","IX","X","XI"][i/5]
  mark.font=preload("res://Cinzel.ttf")
  mark.font_size=46
  mark.pixel_size=.000936
  mark.modulate=Color("fff2c4")
  mark.outline_modulate=Color("21131d")
  mark.outline_size=10
  r.add_child(mark)
 for s in [-1.,1.]:
  var anchor=CENTER+facing*(s*.202)-rising*.304
  var pos=Vector3(anchor.x,4.214,anchor.z)
  r.beam(aged,pos,anchor,.067)
  for y in [.021,.048,.088]:
   r.put(brass if y==.048 else aged,pos+Vector3.UP*(y-.017),Vector3(.101,.032,.098),"rod")
 for i in 2:
  var pivot=Node3D.new()
  pivot.basis=axes
  pivot.position=CENTER+normal*(.028+.027*i)
  r.add_child(pivot)
  hands.append(pivot)
  var reach=.252 if i==0 else .349
  var m=r.mat("ffc057","",.094,.48) if i==0 else r.mat("b5dbd8","",.074,.58)
  var width=.019 if !i else .01
  var length=reach*.941
  var stem=r.put(m,Vector3(0,length*.5-.031,0),Vector3(width,length+.044,.013))
  stem.reparent(pivot,false)
  var fin=r.put(m,Vector3(0,length-.008,0),Vector3(.036,.036,.011))
  fin.rotation.z=PI*.25
  fin.reparent(pivot,false)
  var tail=r.put(m,Vector3(0,-.092,.0),Vector3(.036,.051,.016),"orb")
  tail.reparent(pivot,false)
  var neck=r.beam(m,Vector3(0,-.025,0),Vector3(0,-.094,0),.009)
  neck.reparent(pivot,false)
  var ring=r.put(m,Vector3(0,.149,.002),Vector3(.026,.132,.048),"ring")
  ring.rotation.x=PI*.5
  ring.reparent(pivot,false)
 disc(aged,.036,.032,.079)
 disc(brass,.079,.036,.011)
 r.put(r.mat("75453b","",.068,.35),CENTER+normal*.092,Vector3.ONE*.041,"orb")

func tick(force=false):
 var now=Time.get_ticks_msec()
 if !force and now-old_time<700:return
 old_time=now
 var civil=Time.get_time_dict_from_system()
 var minutes=civil.minute+civil.second/60.
 var hours=fmod(civil.hour+minutes/60.,12.)
 hands[0].basis=Basis(facing,rising,normal)*Basis(Vector3.BACK,-TAU*hours/12.)
 hands[1].basis=Basis(facing,rising,normal)*Basis(Vector3.BACK,-TAU*minutes/60.)

func telescope():
 var r=world
 var a=AXIS.normalized()
 var side=Vector3.UP.cross(a).normalized()
 var head=EYE+a*.443
 var sight=r.mat("3e9c9a","",.114,.65)
 sight.roughness=.137
 for detail in [[0.,.03,.068,bronze],[.009,.134,.042,aged],[.103,.188,.078,brass],[.14,.41,.103,ink],[.38,.81,.148,copper],[.789,.926,.164,bronze],[.899,.954,.194,aged]]:
  r.beam(detail[3],EYE+a*detail[0],EYE+a*detail[1],detail[2])
 for t in [.112,.135,.383,.414,.442,.631,.689,.782,.837,.897,.927]:
  var width=.084 if t<.30 else (.164 if t<.773 else .19)
  r.beam(brass,EYE+a*(t-.008),EYE+a*(t+.008),width)
 var optic=r.put(sight,EYE-a*.003,Vector3(.049,.012,.049),"bead")
 optic.quaternion=Quaternion(Vector3.UP,a)
 for offset in [-.004,.011,.024]:
  var rim=r.put(aged,EYE+a*offset,Vector3(.028,.117,.028),"ring")
  rim.quaternion=Quaternion(Vector3.UP,a)
 r.beam(sight,EYE+a*.944,EYE+a*.956,.156)
 var foot=Vector3(head.x,4.197,head.z)
 r.put(aged,foot+Vector3.UP*.01,Vector3(.292,.052,.292),"rod")
 r.put(brass,foot+Vector3.UP*.048,Vector3(.254,.033,.248),"rod")
 r.put(wood,foot+Vector3.UP*.128,Vector3(.109,.153,.109),"rod")
 r.put(aged,foot+Vector3.UP*.181,Vector3(.168,.028,.168),"rod")
 for s in [-1.,1.]:
  var mount=head+side*.112*s
  r.beam(aged,foot+Vector3.UP*.135,mount-Vector3.UP*.056,.064)
  r.beam(bronze,mount-Vector3.UP*.092,mount,.057)
  r.beam(aged,head,head+side*.137*s,.077)
  r.beam(brass,mount+side*.017*s,mount+side*.053*s,.122)
  r.put(ink,mount+side*.052*s,Vector3.ONE*.056,"orb")
  var blade=EYE+a*.484+side*.071*s
  r.beam(bronze,blade,blade+a*.214,.021)
  for j in 6:
   var theta=j*TAU/6.
   var p=mount+side*.051*s+Vector3.UP*.051*sin(theta)+a*.051*cos(theta)
   r.put(aged,p,Vector3.ONE*.018,"orb")

func painted_glass():
 var r=world
 var mid=Vector3(3.422,2.74,5.399)
 var radius=.822
 var height=2.668
 var spring=1.545
 var depth=height-spring
 var g=SurfaceTool.new()
 g.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in range(81):
  var x=radius*(float(j)/40.-1.)
  var cap=spring+depth*sqrt(maxf(.0,1.-absf(x)/radius))
  for y in [0.,cap]:
   g.set_uv(Vector2(.5-x/(radius*2.),1.-y/height))
   g.set_normal(Vector3.FORWARD)
   g.add_vertex(mid+Vector3(x,y,.0))
  if j:
   for k in [0,2,3,3,1,0]:g.add_index((j-1)*2+k)
 var panel=MeshInstance3D.new()
 panel.mesh=g.commit()
 shade=ShaderMaterial.new()
 shade.shader=preload("res://glass.gdshader")
 shade.set_shader_parameter("pieces",preload("res://beech.png"))
 panel.material_override=shade
 r.add_child(panel)
 r.put(r.rock,mid-Vector3.UP*.067,Vector3(1.938,.128,.162))
 for y in [.0,.893,1.624]:
  r.put(bronze,mid+Vector3(0,y,-.021),Vector3(1.701,.019,.024))
 for s in [-1.,1.]:
  for item in [[.027,.042,-.016,bronze],[.084,.087,.0,r.rock],[.151,.042,-.009,aged]]:
   var base=mid+Vector3(s*(radius+item[0]),0,item[2])
   var pos=base+Vector3.UP*spring
   r.beam(item[3],base,pos,item[1])
   for j in range(1,20):
    var u=j/19.
    var top=mid+Vector3(s*(radius+item[0])*(1.-u*u),spring+(depth+1.3*item[0])*u,item[2])
    r.beam(item[3],pos.lerp(top,-.068),top.lerp(pos,-.068),item[1])
    pos=top
  var a=mid+Vector3(s*.73,.076,-.125)
  r.put(aged,a,Vector3(.154,.027,.154),"rod")
  r.beam(bronze,a+Vector3.BACK*.123-Vector3.UP*.112,a,.031)
  r.candle(a+Vector3.UP*.015,.215+.042*s)
 r.finish.set_shader_parameter("beech",preload("res://beech.png"))
 brightness=r.light(mid+Vector3(0,.641,-.397),"78cbd4",2.59,.827)

func eastlight():
 var r=world
 # Masonry, sill and jambs around a real opening in the east wall.
 var stone=r.mat("beae97","medieval_blocks_03")
 var center=Vector3(5.461,3.926,1.112)
 r.put(r.rock,Vector3(5.52,1.96,0),Vector3(.25,3.92,11.3))
 r.put(r.rock,Vector3(5.52,5.861,0),Vector3(.25,.322,11.3))
 r.put(r.rock,Vector3(5.52,4.81,-2.899),Vector3(.25,1.78,5.514))
 r.put(r.rock,Vector3(5.52,4.81,4.008),Vector3(.25,1.78,3.284))
 for y in [-.067,.018,1.736]:
  r.put(stone,center+Vector3(0,y,.0),Vector3(.516,.099,2.796))
 for j in 3:
  var p=center+Vector3.BACK*(j-1)*.831
  for s in [-1,1]:
   var start=p+Vector3.BACK*.416*s
   r.beam(stone,start,start+Vector3.UP*1.2,.091)
   r.beam(bronze,start+Vector3.FORWARD*s*.054,start+Vector3.FORWARD*s*.054+Vector3.UP*1.105,.032)
   for y in [.067,.123,1.048,1.133]:
    r.put(aged if y in [.067,1.048] else stone,start+Vector3.UP*y,Vector3(.142,.038,.142),"rod")
   for layer in [-1,1]:
    var root=start+Vector3(.039*layer,1.11,.0)
    for i in range(1,17):
     var t=i/16.
     var q=p+Vector3(.039*layer,1.11+.571*t,s*.416*(1.-t*t))
     r.beam(aged if layer<0 else stone,root.lerp(q,-.11),q.lerp(root,-.11),.033 if layer<0 else .065)
     root=q
  var knot=r.put(aged,p+Vector3.UP*1.437,Vector3(.35,.25,.159),"ring")
  knot.rotation.z=.5*PI
  r.put(brass,p+Vector3.UP*1.436,Vector3.ONE*.047,"orb")
  r.beam(bronze,p+Vector3.UP*1.314,p+Vector3.UP*1.61,.015)
 r.put(wood,center+Vector3.UP*.428,Vector3(.042,.043,2.506))
 daylight_lamp=r.light(center+Vector3(-.148,.936,.108),"b6dffc",3.192,.69)

func glow(sun):
 if !shade:return
 shade.set_shader_parameter("daylight",sun)
 # Preserve changing illumination in the room's shared light list.
 for lamp in world.lamps:
  if lamp[0]==daylight_lamp:lamp[1]=.138+.619*sun
  if lamp[0]==brightness:lamp[1]=.182+.762*sun
