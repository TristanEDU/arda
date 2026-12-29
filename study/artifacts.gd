extends RefCounted
var room
var iron
var silver
var old_gold
var soot
var sandstone
var oak
var props

func fit(r):
 seed(33912)
 room=r
 iron=r.mat("282321","medieval_blocks_03",0.,.61)
 silver=r.mat("c8b28b","",.04,.66)
 old_gold=r.worked("d99c5d",.71)
 soot=r.mat("302920","medieval_blocks_03")
 sandstone=r.mat("b4a28d","medieval_blocks_03")
 oak=r.oak
 props=preload("res://dressing.gd").new()
 props.room=r
 props.wood=r.dark
 props.leather=[r.mat("8d5237","brown_leather"),r.mat("913625","brown_leather"),r.mat("27574f","brown_leather")]
 props.trim=r.brass
 props.paper=r.mat("dac495","wood_table_001",.05)
 threshold()
 andirons()
 worktable()
 preload("res://journeyman.gd").new().fit(r)

func threshold():
 var r=room
 preload("res://threshold.gd").new().fit(r)
 props.prop("GothicCabinet_01",Vector3(-2.86,0,4.74),2.05,PI-.08)
 r.block(-2.86,4.74,1.61,.952)
 props.prop("antique_ceramic_vase_01",Vector3(-2.316,2.052,4.63),.328)
 props.stack(Vector3(-3.33,2.053,4.83),3)
 var books=Vector3(-1.852,0.,4.158)
 books.y=preload("res://rug.gd").level(books)-.002
 props.stack(books,4)
 r.block(-1.821,4.125,.419,.765)
 r.satchel.fit(r)
 var scroll=Vector3(-1.746,0.,3.714)
 scroll.y=preload("res://rug.gd").level(scroll)+.039
 props.scroll(scroll,-.657)
 preload("res://arras.gd").new().suspend(r,3,Vector3(-2.88,3.583,5.242),1.548,2.321,PI)
 var mantle=ShaderMaterial.new()
 mantle.shader=preload("res://traveller.gdshader")
 mantle.set_shader_parameter("nap",preload("res://nap.png"))
 mantle.set_shader_parameter("wool",preload("res://quatrefoil_jacquard_fabric.jpg"))
 mantle.set_shader_parameter("hide",preload("res://brown_leather.jpg"))
 r.air.joinery.append(mantle)
 if !preload("res://carven.gd").new().build(r,"res://traveller.oak",mantle):
  push_error("Missing travelling cloak")
 # The cabinet projects past the end of the coffer. Allow shoulders
 # past the stool without walking through the cloak or the brass horn.
 r.block(4.277,-.151,.449,.351)
 r.block(4.269,1.236,.69,2.414)
 var planter=Vector3(4.032,.0027,2.662)
 var glaze=ShaderMaterial.new()
 glaze.shader=preload("res://wilding.gdshader")
 r.air.wilding=glaze
 glaze.set_shader_parameter("grain",preload("res://mossy_rock.jpg"))
 glaze.set_shader_parameter("body",preload("res://medieval_blocks_03.jpg"))
 glaze.set_shader_parameter("pores",preload("res://brown_leather_normal.jpg"))
 if !preload("res://carven.gd").new().build(r,"res://crock.oak",glaze,Transform3D(Basis.IDENTITY,planter)):
  props.prop("brass_pot_01",planter,.54)
  props.prop("fern_02",planter+Vector3.UP*.402,.672,.27)
 r.block(4.032,2.662,.64,.64)
 if !preload("res://carven.gd").new().build(r,"res://herbrail.oak"):
  push_warning("Missing east wall joinery")
 if !preload("res://carven.gd").new().build(r,"res://harvest.oak",glaze):
  push_warning("Missing drying herbs")
 for s in [-1,1]:
  r.put(sandstone,Vector3(s*1.23,.042,5.02),Vector3(1.33,.082,.513))
 r.put(sandstone,Vector3(0,.042,5.02),Vector3(1.116,.082,.513))

func andirons():
 var r=room
 r.put(soot,Vector3(-4.528,1.,0),Vector3(.087,1.83,2.46))
 preload("res://inglenook.gd").new().fit(r)
 for s in [-1,1]:
  for y in [.325,1.058,1.917]:
   r.put(sandstone,Vector3(-4.242,y,1.515*s),Vector3(.846,.071,.674))
  r.put(sandstone,Vector3(-4.163,1.531,1.622*s),Vector3(.441,.897,.457))
  var p=Vector3(-3.866,.26,.832*s)
  r.put(iron,p+Vector3.UP*.296,Vector3(.047,.592,.047),"rod")
  for i in 4:
   r.put(old_gold if i==3 else iron,p+Vector3.UP*[.123,.212,.493,.64][i],Vector3(.092,.027,.092),"rod")
  r.put(iron,p+Vector3.UP*.662,Vector3(.076,.043,.076),"orb")
  r.put(old_gold,p+Vector3.UP*.686,Vector3(.035,.053,.035),"orb")
  for k in 7:
   var a=k*TAU/7.
   var place=p+Vector3(cos(a)*.069,.57,sin(a)*.069)
   r.put(old_gold,place,Vector3.ONE*.012,"orb")
  r.put(iron,p+Vector3.UP*.573,Vector3.ONE*.145,"orb")
  # The rails tenon into the uprights. Each cheek carries a short rear foot.
  for offset in [.11,.21]:
   r.put(iron,p+Vector3(-.031,offset,.0),Vector3(.074,.042,.044))
  r.beam(iron,p+Vector3.UP*.114,p+Vector3(-.49,.114,0),.035)
  r.put(iron,p+Vector3(-.49,.060,0),Vector3(.043,.12,.047))
  for sign_z in [-1,1]:
   var shoe=p+Vector3(.003,.0,.144*sign_z)
   r.beam(iron,p+Vector3.UP*.17,shoe+Vector3.UP*.014,.042)
   r.put(iron,shoe+Vector3.UP*.012,Vector3(.066,.024,.072))

 r.put(iron,Vector3(-3.917,.37,0),Vector3(.053,.042,1.88))
 r.put(iron,Vector3(-3.915,.47,0),Vector3(.039,.029,1.794))
 for i in range(-8,9):
  r.put(iron,Vector3(-3.917,.414,.098*i),Vector3(.026,.16,.026),"rod")
 # Fourteen transverse fingers support the low billets just above the coals.
 for z in [-.913,-.783,-.643,-.502,-.374,-.241,-.096,.044,.187,.324,.47,.598,.738,.883]:
  r.put(iron,Vector3(-4.141,.353,z),Vector3(.439,.032,.025))
 r.put(iron,Vector3(-4.336,.352,.0),Vector3(.038,.036,1.939))
 r.blaze.bed()
 var cinders=CPUParticles3D.new()
 cinders.position=Vector3(-4.107,.491,.0)
 cinders.amount=23
 cinders.lifetime=1.35
 cinders.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
 cinders.emission_box_extents=Vector3(.122,.1,.771)
 cinders.gravity=Vector3(-.137,.72,0)
 cinders.direction=Vector3.UP
 cinders.spread=27.
 cinders.initial_velocity_min=.32
 cinders.initial_velocity_max=.85
 cinders.scale_amount_min=.004
 cinders.scale_amount_max=.009
 cinders.mesh=SphereMesh.new()
 cinders.mesh.radial_segments=4
 cinders.mesh.rings=2
 cinders.mesh.material=r.mat("ff972d","",1.97)
 r.add_child(cinders)

func worktable():
 var r=room
 props.prop("ArmChair_01",preload("res://mantle.gd").CENTRE,1.19,PI+.49)
 r.block(1.228,.815,.952,.961)
 r.papers.desk()
 for casting in ["herons","ewer"]:
  if !preload("res://carven.gd").new().build(r,"res://"+casting+".oak"):
   push_error("Missing desk casting "+casting)
 var herbs=ShaderMaterial.new()
 herbs.shader=preload("res://cuttings.gdshader")
 herbs.set_shader_parameter("atlas",preload("res://acer.png"))
 herbs.set_shader_parameter("fibre",preload("res://brown_leather.jpg"))
 r.air.joinery.append(herbs)
 if !preload("res://carven.gd").new().build(r,"res://cuttings.oak",herbs):
  push_error("Missing field notes")
 # A short roll with its tie facing the writing chair.
 r.papers.scroll(Vector3(.753,1.1,-.123),.069,true)
 for i in range(4):
  var p=Vector3(-1.27+randf_range(-.07,.11),1.0524,-.131+randf_range(-.07,.039))
  coin(p,.022-.0012*i,.75+i*1.233,i)
 coin(Vector3(-1.259,1.0524,-.061),.019,1.31,1)

func coin(p,rad,turn,kind):
 var r=room
 var tin=r.worked("dbcbab",.53) if kind%2 else old_gold
 var metal=r.worked("866543",.71) if kind%2 else r.worked("ba8245",.69)
 var thick=.0039
 r.put(metal,p,Vector3(rad*2.,thick,rad*2.),"turned")
 var face=p+Vector3.UP*.0022
 r.put(tin,face,Vector3(rad*.94,.012,rad*.94),"ring")
 r.put(tin,face,Vector3(rad*.778,.004,rad*.778),"ring")
 var raised=face+Vector3.UP*.00012
 # A five-point leaf on the small coppers and a many-rayed sun on silver.
 var points=[5,8,7,4][kind]
 for i in range(points):
  var a=turn+i*TAU/points
  var stem=Vector3(cos(a),.0,sin(a))*rad
  var tangent=Vector3(-sin(a),0,cos(a))*rad
  r.beam(tin,raised+stem*.119,raised+stem*.672,.0013)
  for s in [-1.,1.]:
   var petal=raised+stem*.334+tangent*.119*s
   r.beam(tin,petal,raised+stem*.641,.0009)
   r.beam(tin,petal,raised+stem*.113,.0013)
 for j in range(24):
  var a=j*PI/12.
  var dir=Vector3(cos(a),.0,sin(a))
  r.put(tin,raised+dir*rad*.861,Vector3.ONE*.0016,"orb")
 r.put(tin,raised,Vector3(rad*.353,.0017,rad*.353),"turned")
