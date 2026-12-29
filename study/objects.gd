extends RefCounted
# The desk and the two tables are mirrors of the same actions as the book.
# This class sees identifiers, counts, local percentages and event types only.
var r
var signals=[]
var pins=[]
var pin_base=0
var metal
var clasp
const NAMES=["Bag End","Bree","Rivendell","Moria","Lórien","Rohan","Gondor","Osgiliath","Mordor","Grey Havens"]
var agents_base=0
var gauge=-1
var hours=preload("res://skyglass.gd").new()
var cabinet=preload("res://cabinet.gd").new()
var kettle=-1
# Measured liquid level on the linen beside the east shelves.
const CUP=Vector3(3.09223,.69284,-.60503)
var tea=-1
var clockwork=-1
var optics=-1
var lantern=preload("res://lamplighter.gd").new()
var here=-1
var star=-1
var pull=-1
var ribbons=[]
var bag=-1
var calls=0
var houses=[-1,-1,-1,-1,-1,-1,-1,-1,-1,-1]
var stairs=-1
var registry=[]
var states=[]
var power
const TOWNS=[[390,356],[535,285],[674,201],[719,431],[970,340],[979,545],[1176,572],[1317,445],[1440,278],[238,261]]
const STONES=["519d99","5685ab","be8355","9180a6","73895e"]
const MEANING={"unknown":"No task signal","approval":"Needs approval","running":"Running","finished":"Finished","error":"Error"}
const SIGNAL={"approval":"ff9837","running":"91e6ea","finished":"bfe389","error":"f45335"}
const CHOIR=Vector3(-2.73,0.,-3.69)
const ATLAS=Vector3(2.77,0.,-3.69)

func add(p,title,action,radius):
 r.radii.append(radius)
 r.targets.append([p,title,[action]])
 return r.targets.size()-1

func build(room):
 r=room
 add(Vector3(-.665,1.32,-.56),"Quill   ·   Editor","editor",.15)
 add(Vector3(.735,1.103,-.136),"Scroll   ·   Clipboard","clipboard",.17)
 add(Vector3(1.2,.86,.908),"Reading chair   ·   Resume work","last",.52)
 add(Vector3(.031,.912,.114),"Desk carving   ·   Bring a window","deskwork",.13)
 add(Vector3(-2.83,1.32,4.34),"Cabinet   ·   Find an application","find",.768)
 add(Vector3(3.712,.54,1.284),"Chest   ·   Household","house",.532)
 add(Vector3(-3.178,.854,2.68),"Quiet chair   ·   World sound","mix",.546)
 add(Vector3(1.138,1.383,-.98),"Oil lamp   ·   Time and weather","settings",.21)
 add(Vector3(-4.28,2.56,-.52),"Candlesticks   ·   Calendar","clock",.34)
 kettle=add(Vector3(-4.095,1.044,.493),"Kettle   ·   Set a reminder","reminder",.238)
 tea=add(CUP,"Tea   ·   Set a reminder","reminder",.091)
 clockwork=add(r.station.CENTER,"Astronomical clock   ·   Book of Days","clock",.398)
 optics=add(r.station.EYE,"Telescope   ·   Look for workspaces","spyglass",.177)
 stairs=add(Vector3(1.806,.91,3.007),"Spiral stair   ·   Upper gallery","loft",.327)
 star=add(Vector3(0,1.072,-8.34),"Star of the Roads   ·   Find your workspaces","lookout",.152)
 bag=add(r.satchel.TARGET,"Traveller’s satchel   ·   Kept files and folders   ·   G","satchel",.358)
 pull=add(r.cedar.PULL,"Writing drawer   ·   Open windows   ·   J","drawer",.163)
 r.courier.build(self)
 for i in 2:
  var stud=preload("res://scriptorium.gd").STUDS[i]+Vector3.BACK*.009
  ribbons.append(add(stud,"","red-ribbon" if i==0 else "gold-ribbon",.066))
 tie(["The Roads","Book of Days"])
 hours.build(self)
 r.shelves.fit(self)
 cabinet.build(r,self)
 metal=r.worked("d4a552",.65)
 clasp=r.worked("946c40",.82)
 table(ATLAS)
 table(CHOIR)
 map_table()
 intaglio()
 lantern.install(self)
 agents_base=r.targets.size()

func tie(names):
 if ribbons.size()!=2 or !(names is Array) or names.size()!=2:return
 if !names.all(func(item):return item is String and !item.is_empty() and item.length()<=24 and !item.contains("\n")):return
 for i in 2:
  r.targets[ribbons[i]][1]=("Red" if i==0 else "Gold")+" ribbon   ·   "+names[i]+"   ·   F"+str(i+1)

func table(p):
 r.block(p.x,p.z,1.78,.93)
 for x in [-1,1]:
  for z in [-1,1]:
   var leg=p+Vector3(.709*x,0,.331*z)
   r.put(r.dark,leg+Vector3.UP*.493,Vector3(.105,.986,.105),"rod")
   for ring in [[.068,.068,.178],[.204,.101,.132],[.252,.038,.158],[.819,.093,.139],[.877,.049,.171]]:
    r.put(r.brass if ring[1]<.05 else r.oak,leg+Vector3.UP*ring[0],Vector3(ring[2],ring[1],ring[2]),"rod")
   r.beam(r.dark,leg+Vector3.UP*.16,leg+Vector3(-.296*x,.78,0),.065)
  r.put(r.oak,p+Vector3(.721*x,.236,0.),Vector3(.062,.067,.679))
  r.put(r.dark,p+Vector3(0,.921,.391*x),Vector3(1.56,.148,.085))
  r.put(r.gold,p+Vector3(0,.886,.434*x),Vector3(1.571,.016,.012))
  for j in 15:
   r.put(r.brass,p+Vector3(-.727+.104*j,.94,.438*x),Vector3.ONE*.032,"orb")
 r.put(r.dark,p+Vector3(0,.22,0),Vector3(1.46,.073,.083))
 r.put(r.dark,p+Vector3(0,1.,0),Vector3(1.779,.067,.921))
 r.put(r.brass,p+Vector3(0,1.038,0),Vector3(1.801,.017,.961))
 r.put(r.oak,p+Vector3(0,1.063,0),Vector3(1.831,.042,.97))
 for x in [-1,1]:
  var t=p+Vector3(x*.81,1.086,-.25)
  r.put(r.brass,t+Vector3.UP*.014,Vector3(.165,.026,.165),"rod")
  r.candle(t+Vector3.UP*.024,.25+.12*float(x>0))
 r.light(p+Vector3(0,1.741,.051),"ecc592",2.28,.605)

func map_table():
 var center=ATLAS+Vector3.UP*1.156
 var page=StandardMaterial3D.new()
 var image=Image.load_from_file(ProjectSettings.globalize_path("res://../art/routes.png"))
 if image and !image.is_empty():
  image.generate_mipmaps()
  page.albedo_texture=ImageTexture.create_from_image(image)
  page.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 page.roughness=.88
 page.albedo_color=Color("bbaf9e")
 var leaf=MeshInstance3D.new()
 leaf.mesh=PlaneMesh.new()
 leaf.mesh.size=Vector2(1.421,.799)
 leaf.material_override=page
 leaf.position=center
 r.add_child(leaf)
 r.put(r.dark,center-Vector3.UP*.058,Vector3(1.437,.026,.808))
 r.put(r.mat("ad926b","wood_table_001"),center-Vector3.UP*.024,Vector3(1.383,.045,.774))
 add(center,"Atlas   ·   Workspaces and windows","roads",.725)
 pin_base=r.targets.size()
 for k in range(10):
  var xy=TOWNS[k]
  var p=center+Vector3((xy[0]/1672.-.5)*1.421,.004,(xy[1]/941.-.5)*.799)
  pin(p,k)

func pin(p,i):
 r.put(clasp,p+Vector3.UP*.003,Vector3(.053,.007,.053),"rod")
 r.put(metal,p+Vector3.UP*.011,Vector3(.044,.011,.044),"rod")
 r.put(clasp,p+Vector3.UP*.028,Vector3(.019,.026,.019),"rod")
 r.put(metal,p+Vector3.UP*.039,Vector3(.034,.006,.034),"rod")
 var stone=r.beacons.lamps[i]
 var center=p+Vector3.UP*.052
 r.put(stone,center,Vector3(.033,.029,.033),"orb")
 for k in 4:
  var a=k*PI*.5+.51
  r.beam(clasp,center+Vector3.DOWN*.019,center+Vector3(cos(a)*.015,.004,sin(a)*.015),.005)
 pins.append(stone)
 add(center,NAMES[i],"settlement-"+str(i+1),.046)
 var caption=Label3D.new()
 caption.font=preload("res://Cinzel.ttf")
 caption.text=NAMES[i]
 caption.font_size=33
 caption.pixel_size=.000665
 caption.rotation.x=-PI*.5
 caption.position=p+Vector3(0,.0017,.058)
 caption.modulate=Color("351d0e")
 caption.outline_modulate=Color("e1c997")
 caption.outline_size=6
 r.add_child(caption)

func alarm(mask):
 if mask<0 or mask>=1024 or mask==calls:return
 calls=mask
 paint_towns()

func urgent(index):
 return houses[index]>0 and (calls & (1<<index))!=0

func towns(line):
 if line.size()!=12:return
 here=line[1].to_int()-1
 for i in pins.size():
  houses[i]=clampi(line[i+2].to_int(),0,10000)
 paint_towns()

func paint_towns():
 for i in pins.size():
  var active=here==i
  var count=houses[i]
  if count<0:continue
  var call=urgent(i)
  var m=pins[i]
  m.emission=Color("ff5927" if call else "ffae5a" if active else "65ded1")
  m.albedo_color=Color("943521" if active else "188578" if count>0 else "805133")
  m.emission_energy_multiplier=2.77 if call else 1.52 if active else (.82 if count>0 else .0)
  r.beacons.seat_lights(i,active,count>0,call)
  r.targets[pin_base+i][1]=NAMES[i]+"   ·   "+("Here" if active else "Travel")+"   ·   "+str(count)+(" window" if count==1 else " windows")
  if call:r.targets[pin_base+i][1]+="   ·   Agent needs attention"
 r.lookout.refresh()

# Input is projected from real points. Ignore objects screened from the eye
# by the landing, main structural timbers, writing desk or solid walls.
const SCREEN=[
 AABB(Vector3(2.546,3.04,-.38),Vector3(2.93,.20,3.86)),
 AABB(Vector3(2.54,2.882,-.375),Vector3(.184,.206,3.83)),
 AABB(Vector3(2.973,.011,2.723),Vector3(.196,2.926,.202)),
 AABB(Vector3(3.235,.0,3.178),Vector3(.597,5.821,.602)),
 AABB(Vector3(4.495,4.005,-.177),Vector3(.856,.17,1.716)),
 AABB(Vector3(-1.864,.791,-1.264),Vector3(3.728,.102,1.342)),
 AABB(Vector3(3.93,.0,-5.473),Vector3(.317,5.56,.419)),
 AABB(Vector3(-4.247,.0,-5.473),Vector3(.317,5.56,.419)),
 AABB(Vector3(-1.413,.0,-5.473),Vector3(.223,5.56,.34)),
 AABB(Vector3(1.196,.0,-5.473),Vector3(.223,5.56,.34))]
func available(index):
 var target=r.targets[index][0]
 var origin=r.cam.get_camera_transform().origin
 var stop=target.move_toward(origin,.034)
 for solid in SCREEN:
  if solid.intersects_segment(origin,stop)!=null:return false
 if index==r.courier.index:return r.courier.target()
 if index==clockwork or index==optics:return r.cam.position.y>4.088
 if index in hours.controls:return hours.reachable(index,origin)
 if index in r.shelves.controls:return r.shelves.accepts(index,origin)
 if index==lantern.pivot:return origin.y<2.51 and origin.x>-3.508 and origin.distance_to(target)<3.35
 if index==tea:return origin.y<2.31 and origin.x>1.22 and origin.distance_to(CUP)<2.36
 if index==bag:return origin.y<2.43 and origin.z<4.08 and origin.distance_to(target)<4.952
 if index in ribbons:return origin.z>.275 and origin.y<2.35 and origin.y>.74 and origin.distance_to(target)<2.23
 if index==pull:return origin.z>.248 and origin.y<2.37 and absf(origin.x)<1.98 and origin.distance_to(target)<4.4
 if index==star:return origin.z< -6.23 and origin.distance_to(target)<2.177
 if index==stairs:return r.cam.position.y<2.638
 if index in cabinet.controls:return r.cam.position.y<2.578 and r.cam.position.distance_to(target)<3.34
 if index>=pin_base and index<pin_base+pins.size():
  # At the far side of the room the atlas is a single object. No accidental trips.
  return r.cam.position.distance_to(ATLAS+Vector3.UP*1.156)<2.09 and r.cam.position.y>1.222
 return true

func detail(index):
 # Give the small foreground objects priority over the broader route to the book.
 return index==r.courier.index or index in ribbons or (index>=pin_base and index<pin_base+pins.size()) or index>=agents_base or index==gauge or index in cabinet.controls or index in hours.controls or index in r.shelves.controls or index==star or index==bag or index==pull or index==kettle or index==tea or index==optics or index==clockwork or index==lantern.pivot

func intaglio():
 var base=CHOIR+Vector3.UP*1.087
 var green=r.mat("39635b","brown_leather")
 r.put(green,base,Vector3(1.458,.008,.762))
 for side in [-1,1]:
  for k in 2:
   r.put(metal,base+Vector3(.0,.004,side*(.363-k*.008)),Vector3(1.406,.0018,.0028))
   r.put(metal,base+Vector3(side*(.703-k*.008),.004,0),Vector3(.003,.0018,.732))
 var atlas=Image.load_from_file(ProjectSettings.globalize_path("res://../art/guild.png"))
 atlas.generate_mipmaps()
 var enamel=ImageTexture.create_from_image(atlas)
 var medallion=convex()
 for i in range(5):
  var rise=cos(PI*(i-2)/5.)
  var p=base+Vector3(.276*(i-2),.0,-.012-.158*rise)
  var h=.149+.109*rise
  var dir=Vector3(0,sin(.214),cos(.214))
  var center=p+Vector3.UP*(h+.108)
  # A different stem and an enamel face for each setting.
  r.put(clasp,p+Vector3.UP*(.5*h),Vector3(.086,h,.086),"rod")
  r.put(r.dark,p+Vector3.UP*(.52*h),Vector3(.098,h*.699,.098),"rod")
  for k in [[.017,.234,.025],[.035,.206,.013],[.052,.177,.021],[.078,.129,.037],[h-.048,.11,.012],[h-.017,.154,.024],[h,.168,.009]]:
   r.put(metal if k[1] in [.206,.129,.154] else clasp,p+Vector3.UP*k[0],Vector3(k[1],k[2],k[1]),"rod")
  for j in range(6):
   var a=j*PI/3.
   var radial=Vector3(cos(a),0,sin(a))
   r.beam(metal,p+radial*.067+Vector3.UP*.05,p+radial*.048+Vector3.UP*(h-.021),.0085)
   r.put(metal,p+radial*.085+Vector3.UP*.058,Vector3.ONE*.019,"orb")
  # Slanted bronze back, raised fillet and a chased wire outer lip.
  for item in [[clasp,.228,-.011,.033],[metal,.231,-.014,.009],[metal,.211,.009,.009]]:
   r.put(item[0],center+dir*item[2],Vector3(item[1],item[3],item[1]),"rod").rotation.x=PI*.5-.214
  var seal=ShaderMaterial.new()
  seal.shader=preload("res://intaglio.gdshader")
  seal.set_shader_parameter("inlay",enamel)
  seal.set_shader_parameter("index",float([3,11,14,13,12][i]))
  var plaque=MeshInstance3D.new()
  plaque.mesh=medallion
  plaque.position=center+dir*.014
  plaque.rotation.x=-.214
  plaque.material_override=seal
  r.add_child(plaque)
  var lip=r.put(clasp,center+dir*.014,Vector3.ONE*.108,"ring")
  lip.rotation.x=PI*.5-.214
  var crest=r.put(metal,center+dir*.013,Vector3.ONE*.103,"ring")
  crest.rotation.x=PI*.5-.214
  for sign in [-1,1]:
   var pivot=center+Vector3.RIGHT*sign*.12
   r.put(clasp,pivot,Vector3(.021,.043,.05),"orb")
   r.beam(metal,pivot,p+Vector3(sign*.087,.051,0),.011)
   r.beam(clasp,pivot,p+Vector3(sign*.032,h-.03,.0),.014)
   for k in 3:
    var ang=sign*(.8+k*.339)
    var bead=center+Vector3(.113*sin(ang),.113*cos(ang),-.023*cos(ang))
    r.put(metal,bead,Vector3.ONE*.015,"orb")
  var cap=center+Vector3(0,.122,-.026)
  var tint=r.mat("664425","",.02,.15).duplicate()
  tint.roughness=.18
  r.put(clasp,cap,Vector3(.057,.042,.057),"orb")
  r.put(tint,cap+Vector3.UP*.013,Vector3(.037,.052,.037),"orb")
  # A footed name holder lined up with the front of the treasure table.
  var plate=base+Vector3(p.x-base.x,.041,.184+.016*cos(i))
  r.put(clasp,plate,Vector3(.245,.087,.021)).rotation.x=-.81
  r.put(r.dark,plate+Vector3(0,.008,.008),Vector3(.229,.076,.011)).rotation.x=-.81
  for side in [-1,1]:
   var pin=plate+Vector3(side*.102,.015,.015)
   r.put(metal,pin,Vector3.ONE*.009,"orb")
   r.beam(clasp,pin,pin-Vector3(0,.054,.045),.009)
  var text=Label3D.new()
  text.position=plate+Vector3(0,.014,.014)
  text.rotation.x=-.81
  text.font=preload("res://Cinzel.ttf")
  text.font_size=31
  text.pixel_size=.000975
  text.modulate=Color("ffe0a1")
  text.outline_modulate=Color("39230f")
  text.outline_size=2
  r.add_child(text)
  signals.append([center,tint,text,seal])
 power=r.mat("83a29a","",.32,.49).duplicate()
 var bezel=base+Vector3(0,.014,.319)
 r.put(clasp,bezel,Vector3(.129,.026,.129),"rod")
 r.put(metal,bezel+Vector3.UP*.011,Vector3(.111,.014,.111),"rod")
 r.put(power,bezel+Vector3.UP*.017,Vector3(.087,.035,.087),"orb")
 gauge=add(bezel+Vector3.UP*.022,"Seal   ·   Household","house",.069)
 add(base+Vector3(0,.24,-.031),"The Istari   ·   All agents","istari",.54)

func convex():
 var surface=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for ring in 5:
  for k in 48:
   for vertex in ([0,2,3] if ring==0 else [0,1,2,0,2,3]):
    var a=TAU*(k+int(vertex in [1,2]))/48.
    var radius=(ring+int(vertex>=2))*.2
    var v=Vector2(cos(a),sin(a))*radius
    surface.set_uv(Vector2(.5+v.x*.5,.5-v.y*.5))
    surface.set_normal(Vector3(v.x*.131,v.y*.131,1.).normalized())
    surface.add_vertex(Vector3(v.x*.103,v.y*.103,.007*(1.-radius*radius)))
 surface.generate_tangents()
 return surface.commit()

func vitals(data):
 cabinet.read(data)
 var readings=[]
 if data[1].to_int()>=0:readings.append("CPU "+data[1]+"%")
 if data[2].to_int()>=0:readings.append("RAM "+data[2]+"%")
 var battery=data[3].to_int()
 if battery>=0:readings.append("Battery "+str(battery)+"%")
 power.emission=Color("f37435" if battery>=0 and battery<20 else "82b5af" if data[5]=="1" else "8b7b76")
 r.targets[gauge][1]="Household   ·   "+"   ·   ".join(readings)

func show_agents(data):
 var ids=[]
 var valid=[]
 for record in data:
  if !(record is Array) or record.size() not in [4,5] or !(record[0] is String) or !(record[1] is String) or !(record[3] is String):continue
  if record[0].length()>24 or !record[0].is_valid_identifier() or record[1].length()>24 or record[0] in ids:continue
  if typeof(record[2]) not in [TYPE_INT,TYPE_FLOAT]:continue
  ids.append(record[0])
  valid.append(record)
  if ids.size()==signals.size():break
 if registry!=ids:
  registry=ids
  while r.targets.size()>agents_base:
   r.targets.pop_back()
   r.radii.pop_back()
   r.marks.pop_back().queue_free()
  for i in ids.size():
   add(signals[i][0],valid[i][1],"agent-"+ids[i],.14)
   r.marker()
  if r.focus>=agents_base:r.focus=-1
  if r.chosen>=agents_base:r.chosen=-1
 states=[]
 var alert=false
 for i in signals.size():
  var tint=signals[i][1]
  var seal=signals[i][3]
  if i>=valid.size():
   seal.set_shader_parameter("claimed",false)
   tint.emission_energy_multiplier=0.
   tint.albedo_color=Color("544b3f")
   signals[i][2].text=""
   continue
  var row=valid[i]
  var used=clampi(int(row[2]),-1,100)
  var kind=row[3] if MEANING.has(row[3]) else "unknown"
  var warning=used>=90
  if kind in ["approval","error"]:alert=true
  states.append(kind)
  signals[i][2].text=row[1]
  var emblem=clampi(int(row[4]),0,15) if row.size()>=5 and typeof(row[4]) in [TYPE_INT,TYPE_FLOAT] else i
  seal.set_shader_parameter("claimed",true)
  seal.set_shader_parameter("index",float(emblem))
  seal.set_shader_parameter("glow",0. if kind=="unknown" and !warning else .94)
  seal.set_shader_parameter("tint",Color(SIGNAL.get(kind,"fcd37e")))
  tint.albedo_color=Color(STONES[i])
  tint.emission=Color(SIGNAL.get(kind,"d9983a" if warning else STONES[i]))
  tint.emission_energy_multiplier=.032 if kind=="unknown" and !warning else 1.66
  r.targets[agents_base+i][1]=row[1]+"   ·   "+MEANING[kind]+("   ·   Limit used %d%%"%used if used>=0 else "")
 r.gem.set_shader_parameter("attention",float(alert))

func update(t):
 hours.update()
 cabinet.animate(t)
 for i in states.size():
  if states[i] not in ["running","approval"]:continue
  var weight=1.5+.78*sin(t*3.) if states[i]=="approval" else 1.28+.37*sin(t*1.29)
  signals[i][1].emission_energy_multiplier=weight
  signals[i][3].set_shader_parameter("glow",weight)

func demo():
 vitals("machine 21 67 83 0 1".split(" "))
 cabinet.animate(.01)
 show_agents([["codex","Codex",28,"approval",0],["claude","Claude",-1,"unknown",1],["grok","Grok",91,"running",2],["grokbot","Grok Bot",9,"finished",5],["cursor","Cursor",-1,"error",6]])
 towns("towns 6 2 0 3 0 1 0 1 0 0 0".split(" "))

func verify():
 demo()
 var ok=pins.size()==10 and registry.size()==5 and r.targets.size()==r.radii.size() and r.marks.size()==r.targets.size()
 var size=r.get_viewport().get_visible_rect().size
 r.handle_command("shelves 31")
 for i in [1,2,3,5,6,7,8,10,11]:
  var view=r.travel.landmark(i,size)
  r.cam.position=view[0]
  r.face(view[2],view[1])
  r.cam.force_update_transform()
  var group=[3,kettle] if i==1 else range(pin_base,pin_base+pins.size()) if i==7 else range(agents_base,agents_base+registry.size())
  if i==2:group=r.shelves.controls
  if i==3:group=[star]
  if i==5:group=[bag]
  if i==6:group=hours.controls
  if i==10:group=[clockwork,optics]
  if i==11:group=cabinet.controls
  r.chosen=-1
  r.cycle_objects(1)
  var first=r.chosen
  # From the doorway the doors stay ahead of the bag beside them.
  var lead=6 if i==5 else (kettle if i==1 else group[0])
  print("First Tab at ",i+1," selected ",first," expected ",lead," ",first==lead)
  ok=ok and first==lead
  r.chosen=-1
  for target in group:
   var point=r.cam.unproject_position(r.targets[target][0])
   r.select_object(point,size)
   print("Direct ",r.targets[target][2][0]," ",Vector2i((point/size*1000).round())," found ",r.focus==target)
   ok=ok and r.focus==target and r.in_frame(r.targets[target][0])
  for offset in [Vector2.ZERO,Vector2(4,0),Vector2(0,4),Vector2(0,-4),Vector2(-4,0)]:
   for target in group:
    var point=r.cam.unproject_position(r.targets[target][0])+offset
    r.select_object(point,size)
    ok=ok and r.focus==target
 # Look down past the shelf. The small cup is within reach and the
 # cabinet behind it continues to own the rest of its original area.
 r.cam.position=r.travel.landmark(2,size)[0]
 r.face(-.77,-2.19)
 r.cam.force_update_transform()
 r.chosen=-1
 var cup_ok=available(tea) and r.in_frame(CUP) and r.targets[tea][2][0]=="reminder"
 for offset in [Vector2.ZERO,Vector2(4,0),Vector2(0,4),Vector2(0,-4),Vector2(-4,0)]:
  r.select_object(r.cam.unproject_position(CUP)+offset,size)
  cup_ok=cup_ok and r.focus==tea
 r.cam.position=r.travel.landmark(0,size)[0]
 r.cam.force_update_transform()
 cup_ok=cup_ok and !available(tea)
 print("Tea within reach at the shelf, clear of the desk ",cup_ok)
 ok=ok and cup_ok
 # Look right across the hearth to the swinging reading light.
 r.cam.position=r.travel.landmark(1,size)[0]
 r.face(-.059,2.907)
 r.cam.force_update_transform()
 var centre=size*.5
 var wick=lantern.pivot
 var within=wick>=0 and r.in_frame(r.targets[wick][0]) and r.targets[wick][2][0]=="lamplight"
 r.chosen=-1
 for offset in [Vector2.ZERO,Vector2(4,0),Vector2(0,4),Vector2(0,-4),Vector2(-4,0)]:
  r.select_object(centre+offset,size)
  within=within and r.focus==wick
 var dim=lantern.light.light_energy
 r.handle_command("lamp high")
 lantern.update(.4,1.)
 within=within and lantern.light.light_energy>dim*2. and lantern.ratio>.99
 r.handle_command("lamp low")
 lantern.update(.4,1.)
 within=within and lantern.light.light_energy<dim*1.1 and lantern.ratio<.01
 print("Reading lamp within reach and responds to the wick ",within)
 ok=ok and within
 var desk=r.travel.landmark(0,size)
 r.cam.position=desk[0]
 r.face(desk[2],desk[1])
 r.cam.force_update_transform()
 for k in ribbons+[1,pull]:
  var at=r.cam.unproject_position(r.targets[k][0])
  for off in [Vector2.ZERO, Vector2(4.,0.),Vector2(-4.,0.),Vector2(0.,4.),Vector2(0.,-4.)]:
   r.select_object(at+off,size)
   if r.focus!=k:ok=false
  print("Desk ",k," ",r.targets[k][1]," ",Vector2i(((at/size)*1000.).round())," chosen ",r.focus)
 var window=r.travel.landmark(6,size)
 r.cam.position=window[0]
 r.face(window[2],window[1])
 r.cam.force_update_transform()
 r.chosen=-1
 for anchor in [Vector2(.476,.743),Vector2(.5,.683),Vector2(.534,.697)]:
  r.select_object(anchor*size,size)
  if r.focus!=-1:
   push_error("Floor intercepted by "+str(r.focus))
   ok=false
 r.select_object(r.cam.unproject_position(r.targets[5][0]),size)
 ok=ok and r.focus==5
 print("Valley opens the Council. Three stone floor points clear ",ok)
 ok=hours.verify(size) and ok
 var seat=r.travel.LOOKS[2]
 r.cam.position=seat[0]
 r.face(seat[2],seat[1])
 r.cam.force_update_transform()
 for mask in [0,1,13,4,31]:
  r.handle_command("shelves "+str(mask))
  for i in r.shelves.controls.size():ok=ok and (available(r.shelves.controls[i])==bool(mask & (1<<i)))
 r.handle_command("shelves -1")
 r.handle_command("shelves 47")
 ok=ok and r.shelves.shown==31
 print("Reachable folder markers match the shelf mask ",ok)
 for wanted in [3,0,1,68,-1,2,0]:
  r.handle_command("satchel "+str(wanted))
  var seen=0
  for item in r.satchel.parcels:
   if item.visible:seen+=1
  ok=ok and seen==clampi(wanted,0,3)
 print("Scrolls reflect the bounded count ",ok)
 var terrace=r.travel.LOOKS[3]
 r.cam.position=terrace[0]
 r.face(terrace[2],terrace[1])
 r.cam.force_update_transform()
 var pose=r.cam.transform
 r.lookout.begin()
 r.lookout.tick(.21,size)
 ok=ok and r.lookout.eye.current and !r.cam.current and r.lookout.hit(r.lookout.centres[0])==-1
 r.lookout.tick(.43,size)
 var frame=Rect2(Vector2.ZERO,size)
 for i in range(10):
  var lamp=r.lookout.centres[i]
  var flag=r.lookout.numbers[i]
  var targetable=frame.has_point(lamp) and frame.has_point(flag) and r.lookout.hit(lamp)==i and r.lookout.hit(flag)==i
  print("Standard ",i+1," ",Vector2i((flag/size*1000).round())," found ",targetable)
  ok=ok and targetable
 alarm(5)
 ok=ok and urgent(0) and urgent(2) and !urgent(1) and r.targets[pin_base][1].contains("attention")
 alarm(0)
 ok=ok and !urgent(0) and !r.targets[pin_base][1].contains("attention")
 r.lookout.set_choice(9)
 r.lookout.leave()
 ok=ok and r.cam.current and !r.lookout.visible and r.cam.transform==pose and r.lookout.choice==-1
 vitals("machine -1 73 -1 0 0".split(" "))
 ok=ok and !cabinet.needles[0].visible and cabinet.needles[1].visible and cabinet.fire.emission_energy_multiplier<.05
 vitals("machine 30 81 14 1 1".split(" "))
 cabinet.animate(.5)
 ok=ok and cabinet.needles[0].visible and cabinet.actual[0]==30. and cabinet.actual[1]>67. and cabinet.fire.emission_energy_multiplier>1.
 print("Below the gallery, the chest can be reached from the floor only")
 r.cam.position=Vector3(3.623,4.91,1.291)
 ok=ok and !available(13)
 r.cam.position=Vector3(2.16,1.682,1.21)
 ok=ok and available(13) and !available(optics)
 var player=r.cam.transform
 for i in pins.size():
  r.spy.begin(i)
  r.spy.tick(.117,size)
  ok=ok and r.spy.centred==i and r.spy.eye.current and pins[i]==r.beacons.lamps[i]
  r.spy.pan(Vector2(.0,.215))
  ok=ok and r.spy.centred<0
  r.spy.leave()
  ok=ok and !r.spy.visible and r.cam.current and r.cam.transform==player
 r.cam.position=r.start
 ok=ok and !available(pin_base) and !available(star)
 show_agents([["codex","Codex",-1,"unknown",0]])
 ok=ok and r.targets.size()==agents_base+1 and r.targets.back()[2][0]=="agent-codex"
 show_agents([])
 ok=ok and r.targets.size()==agents_base and r.targets.size()==r.marks.size() and r.targets.size()==r.radii.size()
 print("Physical hearth, agent and settlement checks ",ok)
 return ok
