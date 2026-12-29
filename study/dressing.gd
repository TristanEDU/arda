extends RefCounted

var room
var leather
var trim
var paper
var wood
var ink

func prop(name,p,height,angle=0.):
 var reduced=not room.cinema and name in ["shrub_01","mountainside"] and p.z< -8.
 var path="res://props/"+name+"/"+name+("-low" if reduced else "")+".gltf"
 var obj=load(path).instantiate()
 var pivot=Node3D.new()
 room.add_child(pivot)
 pivot.add_child(obj)
 var bounds=AABB()
 for mesh in obj.find_children("*","MeshInstance3D",true,false):
  if (name=="fir_sapling" and mesh.name in ["fir_sapling_b","fir_sapling_c"]) or (name=="fern_02" and mesh.name!="fern_02_b") or (name=="flower_heliophila" and str(mesh.name).ends_with("_small")):

   mesh.hide()
   continue
  if name in ["ArmChair_01","treasure_chest"]:
   var treatment=ShaderMaterial.new()
   treatment.shader=preload("res://saddler.gdshader")
   var label="Armchair_01" if name=="ArmChair_01" else name
   var directory="res://props/"+name+"/textures/"+label
   treatment.set_shader_parameter("old_grain",load(directory+"_diff_1k.jpg"))
   treatment.set_shader_parameter("finish",load(directory+"_arm_1k.jpg"))
   treatment.set_shader_parameter("relief",load(directory+"_nor_gl_1k.jpg"))
   if name=="treasure_chest":preload("res://irradiance.gd").resting(treatment,"coffer")
   treatment.set_shader_parameter("coffer",name=="treasure_chest")
   treatment.set_shader_parameter("leather",preload("res://saddler.png"))
   treatment.set_shader_parameter("pore",preload("res://brown_leather_normal.jpg"))
   mesh.material_override=treatment
  if p.z< -5.6:mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var box=mesh.global_transform*mesh.get_aabb()
  bounds=box if !bounds.has_volume() else bounds.merge(box)
 if bounds.size.y<.001:
  push_warning("No bounds "+name)
  pivot.queue_free()
  return
 obj.position-=Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)
 pivot.scale=Vector3.ONE*height/bounds.size.y
 pivot.position=p
 pivot.rotation.y=angle
 return pivot

func stack(p,n):
 for i in n:
  var h=randf_range(.05,.098)
  var angle=randf_range(-.32,.32)
  var w=randf_range(.29,.43)
  # Preserve the established layout seed while varying the workmanship.
  var rhythm=leather.pick_random()
  var v=Vector3(randf_range(-.027,.027),0,randf_range(-.029,.029))
  var center=p+v+Vector3.UP*h*.5
  if rhythm==leather[0]:angle+=.179
  room.bindery.volume(center,w,h,angle,i==n-1)
  p.y+=h
 return p

func scroll(p,angle):
 room.papers.scroll(p,angle)

func dress(r):
 room=r
 seed(329)
 trim=r.brass
 wood=r.dark
 ink=r.mat("302421")
 paper=r.mat("ffe2a2","wood_table_001",.047)
 leather=[r.mat("8d5237","brown_leather"),r.mat("913625","brown_leather"),r.mat("27574f","brown_leather")]
 for side in [-1,1]:
  var pot=Vector3(3.244*side,.605,-5.399)
  var height=.39 if side<0 else .317
  prop("fern_02",pot+Vector3.UP*(height*.861),.303 if side<0 else .265,side*.865)
  r.put(r.rock,Vector3(side*5.32,2.91,-5.48),Vector3(.8,5.85,1.3))
 # The corner by the fire
 var shawl=preload("res://mantle.gd")
 var rocker=Transform3D(Basis(Vector3.UP,shawl.TURN),shawl.ROCKER)
 if !preload("res://carven.gd").new().build(r,"res://harper.oak",null,rocker):
  push_error("Missing the fireside chair")
  prop("Rockingchair_01",shawl.ROCKER,1.41*shawl.WRAP,shawl.TURN)
 preload("res://mantle.gd").new().make(r,true)
 # The space between the rocker and the travelling kit is a passage
 # to the lower bookcase. Allow the low runners to extend past the seat.
 r.block(-3.168,2.64,1.264,.744)
 var fuel=preload("res://kindling.gd").new()
 prop("wicker_basket_01",fuel.CENTRE,.30,fuel.ANGLE)
 r.block(fuel.CENTRE.x,fuel.CENTRE.z,1.064,.88)
 fuel.stack(r)
 r.block(-3.108,-2.33,.51,.52)
 var jar=prop("antique_ceramic_vase_01",Vector3(-3.991,2.23,.783),.396)
 var saltglaze=ShaderMaterial.new()
 saltglaze.shader=preload("res://saltglaze.gdshader")
 saltglaze.set_shader_parameter("flowers",preload("res://props/antique_ceramic_vase_01/textures/antique_ceramic_vase_01_diff_1k.jpg"))
 saltglaze.set_shader_parameter("tooth",preload("res://props/antique_ceramic_vase_01/textures/antique_ceramic_vase_01_nor_gl_1k.jpg"))
 saltglaze.set_shader_parameter("glaze",preload("res://quarry.png"))
 for part in jar.find_children("*","MeshInstance3D",true,false):
  part.material_override=saltglaze
 prop("brass_candleholders",Vector3(-4.011,2.23,-.52),.46,1.54)
 preload("res://herbalist.gd").new().gather(r)
 preload("res://bower.gd").new().collect(r)
 prop("wooden_ladder",Vector3(3.76,0,-2.535),1.78,0.)
 r.block(3.76,-2.535,1.289,.675)
 # The three shoes stay within the original stool's walking clearance.
 r.block(2.98,-.53,.57,.57)
 var coffer=prop("treasure_chest",Vector3(3.896,.00293,1.268),.94,-1.31)
 preload("res://escutcheon.gd").new().make(r,coffer)
 r.block(3.896,1.268,1.162,1.52)
 prop("wooden_lantern_01",Vector3(1.534,.02383,3.685),.64)

 var pendant=prop("lantern_chandelier_01",Vector3(0,3.75,1.325),1.78)
 r.lantern_glass.shader=preload("res://honeyglass.gdshader")
 r.lantern_glass.set_shader_parameter("flecks",preload("res://brown_leather.jpg"))
 for mesh in pendant.find_children("*","MeshInstance3D",true,false):
  if mesh.mesh.get_surface_count()!=3:continue
  mesh.set_surface_override_material(1,r.lantern_glass)
  mesh.set_surface_override_material(2,r.mat("ffc481","",2.61))
 r.light(Vector3(.0,4.462,1.322),"ffc07d",3.91,.796)
 r.light(Vector3(0,3.57,1.315),"f6b363",3.45,1.2)
 # Pages, seals and correspondence
 stack(Vector3(-1.55,1.05,-.34),5)
 stack(Vector3(1.57,1.05,-.31),3)
 stack(Vector3(-1.78,.027,.39),6)
 stack(Vector3(-1.39,.027,.49),3)
 r.block(-1.65,.42,.72,.38)
 stack(Vector3(-.327,1.06,-.929),4)
 for i in 2:scroll(Vector3(.614,1.101,-1.025+i*.093),-.033)
 scroll(Vector3(.577,1.165,-.978),-.035)
 prop("brass_goblets",Vector3(.588,1.06,-.431),.21,.48)
 prop("vintage_oil_lamp",Vector3(1.15,1.053,-1.03),.61,-.51)
 prop("antique_ceramic_vase_01",Vector3(-2.099,.606,-5.401),.398)
 prop("fern_02",Vector3(-2.099,.95,-5.38),.263,-1.627)
 for j in range(3):
  scroll(Vector3(-1.05,1.092,-.99+j*.097),-.07*j)
