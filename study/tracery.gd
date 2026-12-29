extends RefCounted
# Carvings follow actual front faces and overhangs. There is no screen-space scenery.
var r
var ashlar
var mould
var soot
var iron
var pieces=[]
var dressing

func fit(room):
 r=room
 seed(7731)
 ashlar=r.mat("b7a997","medieval_blocks_03")
 mould=r.mat("b19f87","medieval_blocks_03")
 soot=r.mat("3b322a","medieval_blocks_03")
 iron=r.mat("433525","",.018,.61)
 dressing=preload("res://dressing.gd").new()
 dressing.room=r
 dressing.trim=r.brass
 dressing.wood=r.dark
 dressing.paper=r.mat("cebb90","wood_table_001")
 dressing.leather=[r.mat("326057","brown_leather"),r.mat("6d2921","brown_leather"),r.mat("926840","brown_leather")]
 for i in 4:
  var mat=ShaderMaterial.new()
  mat.shader=preload("res://relief.gdshader")
  mat.set_shader_parameter("relief",load("res://lintel.png"))
  mat.set_shader_parameter("band",float(i))
  mat.set_shader_parameter("stone",i<2)
  pieces.append(mat)
 stones()
 overmantel()
 beams()
 supper()
 preload("res://mantle.gd").new().make(r)

func stones():
 # Keep the flag joints rough. Firelight on the dry path is broad.
 var material=ShaderMaterial.new()
 material.shader=preload("res://flagstone.gdshader")
 preload("res://irradiance.gd").resting(material,"ground")
 preload("res://irradiance.gd").resting(material,"passage","passage","tracked")
 material.set_shader_parameter("inclusions",preload("res://freestone.png"))
 material.set_shader_parameter("flags",preload("res://quarry.png"))
 material.set_shader_parameter("pits",preload("res://mossy_rock_normal.jpg"))
 material.set_shader_parameter("carbon",preload("res://char.png"))
 material.set_shader_parameter("damage",preload("res://mossy_rock.jpg"))
 r.air.stones=material
 preload("res://paving.gd").new().interior(r,material)
 var selvage=ShaderMaterial.new()
 selvage.shader=preload("res://selvage.gdshader")
 selvage.set_shader_parameter("yarn",preload("res://nap.png"))
 r.air.joinery.append(selvage)
 if !preload("res://carven.gd").new().build(r,"res://selvage.oak",selvage):
  push_error("Missing carpet binding")
 if !preload("res://carven.gd").new().build(r,"res://keystone.oak"):
  push_error("Missing swallow-tail cramp")
 for s in [-1,1]:
  for v in range(4):
   var edge=Vector3(s*4.27,.01,-4.02+v*2.64)
   for k in 4:
    var q=edge+Vector3(randf_range(-.37,.18),.007,randf_range(-.64,.64))
    r.put(ashlar,q,Vector3(.025,.016,.033),"orb")
 preload("res://rug.gd").new().tassels(r)

func plaque(band,p,width,height,angle,roll=0.):
 var n=MeshInstance3D.new()
 n.mesh=QuadMesh.new()
 n.mesh.size=Vector2(width,height)
 n.material_override=pieces[band]
 n.position=p
 n.basis=Basis(Vector3.UP,angle)*Basis(Vector3.BACK,roll)
 n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 r.add_child(n)

func overmantel():
 # Fieldstone chimney breast and mortised timber hood.
 r.put(ashlar,Vector3(-4.461,2.592,0),Vector3(.418,.764,3.816))
 for row in [[2.255,.064,.54],[2.933,.092,.515],[3.043,.124,.411],[3.131,.054,.323]]:
  r.put(mould,Vector3(-4.415,row[0],0),Vector3(row[2],row[1],3.892))
 var bay=ShaderMaterial.new()
 bay.shader=preload("res://songstone.gdshader")
 bay.set_shader_parameter("limestone",preload("res://freestone.png"))
 bay.set_shader_parameter("charred",preload("res://char.png"))
 bay.set_shader_parameter("rasp",preload("res://medieval_blocks_03_normal.jpg"))
 bay.set_shader_parameter("bloom",preload("res://mossy_rock.jpg"))
 r.air.joinery.append(bay)
 if !preload("res://carven.gd").new().build(r,"res://songstone.oak",bay):
  push_error("The bay tree carving is missing")
 preload("res://cowl.gd").new().fit(r)
 for s in [-1,1]:
  # Return the dressed jamb into the jamb wall. A narrow blade of
  # daylight used to be visible between the pier and the chimney breast.
  for k in 6:
   var centre=Vector3(-4.167+.004*cos(k+s),.181+.322*k,1.721*s)
   r.put(ashlar,centre,Vector3(.498,.319,.338))
  r.put(mould,Vector3(-4.049,.094,s*1.686),Vector3(.519,.187,.469))
  r.put(mould,Vector3(-4.109,1.944,s*1.692),Vector3(.618,.071,.414))
 # Shadow pockets under the mantel lip and the brass ironwork.
 plaque(2,Vector3(-3.811,2.095,0),3.83,.207,PI*.5)
 var angle=ShaderMaterial.new()
 angle.shader=preload("res://smokebeam.gdshader")
 angle.set_shader_parameter("iron_scale",preload("res://char.png"))
 angle.set_shader_parameter("hammer",preload("res://brown_leather_normal.jpg"))
 angle.set_shader_parameter("ash",preload("res://medieval_blocks_03.jpg"))
 r.air.joinery.append(angle)
 if !preload("res://carven.gd").new().build(r,"res://smokebeam.oak",angle):
  push_error("The iron mantel is missing")
 r.put(ashlar,Vector3(-4.018,2.206,0),Vector3(.534,.048,4.13))
 dressing.prop("brass_vase_02",Vector3(-4.03,2.23,1.126),.41,.88)
 dressing.prop("metal_jug",Vector3(-4.,2.23,-1.075),.264,-.35)
 dressing.prop("wooden_bucket_01",Vector3(-3.845,.00173,2.293),.391,-.389)
 preload("res://kindling.gd").new().debris(r)
 var shavings=ShaderMaterial.new()
 shavings.shader=preload("res://sweepings.gdshader")
 shavings.set_shader_parameter("charcoal",preload("res://char.png"))
 shavings.set_shader_parameter("timber",preload("res://tinder.png"))
 preload("res://carven.gd").new().build(r,"res://sweepings.oak",shavings)
 var boots=ShaderMaterial.new()
 boots.shader=preload("res://wanderer.gdshader")
 boots.set_shader_parameter("hide",preload("res://brown_leather.jpg"))
 boots.set_shader_parameter("grain",preload("res://brown_leather_normal.jpg"))
 boots.set_shader_parameter("scars",preload("res://char.png"))
 boots.set_shader_parameter("dust",preload("res://medieval_blocks_03.jpg"))
 r.air.joinery.append(boots)
 if !preload("res://carven.gd").new().build(r,"res://wanderer.oak",boots):
  push_error("The walking boots are missing")
 preload("res://firetools.gd").new().forge(r)

func beams():
 for s in [-1,1]:
  for z in [-3.95,-1.36,1.23,3.82]:
   if s==-1 and abs(z)<2:continue
   if s==1 and z>0:continue
   plaque(2,Vector3(4.705*s,4.588,z),2.282,.214,-PI*.5*s)
   for y in [.281,4.404]:
    r.put(r.brass,Vector3(4.758*s,y,z),Vector3(.072,.033,2.423))
  plaque(1,Vector3(1.597*s,1.56,4.964),2.21,.216,PI,PI*.5)

func supper():
 # The hand-turned stand and everything on its linen share the room
 # coordinates of the three feet. Keep the apple from the old dish.
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://tea.gdshader")
 mat.set_shader_parameter("linen",preload("res://rosehips.png"))
 mat.set_shader_parameter("thread",preload("res://nap.png"))
 mat.set_shader_parameter("grain",preload("res://walnut.png"))
 mat.set_shader_parameter("minerals",preload("res://quarry.png"))
 mat.set_shader_parameter("scratches",preload("res://brown_leather.jpg"))
 if r.gem.get_shader_parameter("silver"):
  for key in ["cast_day","cast_night","scale","silver"]:
   mat.set_shader_parameter(key,r.gem.get_shader_parameter(key))
 r.air.joinery.append(mat)
 var frame=preload("res://carven.gd").new()
 if frame.build(r,"res://teastand.oak"):
  var board=preload("res://carven.gd").new()
  if board.build(r,"res://breakfast.oak",mat):
   var root=Vector3(2.98,.63947,-.53)
   dressing.prop("food_apple_01",root+Vector3(-.057,0,.035).rotated(Vector3.UP,-.338),.092,-.3)
  else:push_error("Incomplete breakfast on the table")
 else:push_error("The table is missing")
 dressing.prop("jug_01",Vector3(4.886,3.241,.117),.229,-.57)
 dressing.scroll(Vector3(-.968,.065,-1.706),.415)
 dressing.scroll(Vector3(-1.039,.069,-1.842),.177)
 # Place both sets of field notes between the four turned feet. Leave
 # the outermost volume clear of the brass shoe at (4.623, 1.365).
 dressing.stack(Vector3(4.837,3.241,.562),4)
 dressing.stack(Vector3(4.744,3.241,1.008),2)
 for i in range(11):
  var edge=Vector3(2.455,.03,3.065+i*.03)
  r.beam(r.mat("c7ac84"),edge,edge+Vector3(.086,.0,.024),.005)
