extends RefCounted
# Heavy warp and weft over small suspension loops. Mesh and fringe use
# one continuous deformation so loose threads stay caught in the weave.
const UP=Vector3.UP
const WIDTH=100
const DROP=56
var frame
var rng=RandomNumberGenerator.new()
var roll
var bias
var size
var hang
var angle
var toward
var across
var pos
var pins
var repair
var room
var x=PackedVector3Array()
var c=PackedColorArray()
var uv=PackedVector2Array()
var indices=PackedInt32Array()

func set_point(q,at,ink):
 x.append(q)
 c.append(ink)
 uv.append(at)

func edge(a,b,d,e):
 indices.append_array(PackedInt32Array([a,b,e,e,d,a]))

func form(u,v):
 # Weight collects below the ties. Half a turn on the higher corner
 # makes the long edges twist independently.
 var half=u-.5
 var neck=sin(u*pins*PI)
 var line=sin(u*PI)
 var bow=sin(v*PI*.81)
 var drag=lerpf(.013,.064,v)*line
 var warp=u*TAU*pins
 var leave=smoothstep(.0,.38,v)
 var sweep=v*.31+bow*1.18
 var shift=sin(roll+half*5.3+sweep)
 var drape=sin(warp+.86*sweep+shift*(.31+v*.11))
 var hem=smoothstep(.833,1.,v)
 var tuck=sin(2.73*warp-1.3*sweep+roll)
 var outer=pow(absf(half*2.),4.)
 var a=half*size.x*(.961+.039*leave)
 a+=v*.016*shift+.031*bow*sin(roll+1.33*u)+.006*hem*drape
 var b= -size.y*v-.023*neck*neck*(1.-leave)-drag
 b+=half*bias*(.13+.87*leave)+v*(.009*drape+.005*tuck)
 b+=hem*(.037*outer+.012*shift)
 var z=lerpf(.012,.019,leave)*drape+.004*tuck
 z+=leave*outer*(.035*sin(half*34.+sweep+roll)+.019*cos(17.*u+roll))
 z+=leave*(.029*sin(u*13.+shift+roll)+.112*bow*shift+.043*bow)
 z+=hem*(.008*sin(33.*u+roll)+.011*sin(46.*u))
 return Vector3(a,b,z)

func surface():
 for j in range(DROP+1):
  var v=float(j)/DROP
  for i in range(WIDTH+1):
   var u=float(i)/WIDTH
   var fold=form(u,v)
   var wear=sin(3.72*u+v*14.+roll)
   var shade=clampf(.91+.048*wear+.063*sin(2.1*v+u*5.)+fold.z*.736,.517,1.)
   shade*=.833+.167*smoothstep(0.,.055,v)
   set_point(fold,Vector2(u,v),Color(shade,0.,.5))
   if i*j>0:
    var end=x.size()-1
    edge(end-WIDTH-2,end-WIDTH-1,end-1,end)

func tassel(u,l,thread_width,tint):
 var base=form(u,1.)
 var end=base+Vector3(rng.randf_range(-.018,.022),-l,rng.randf_range(-.036,.023))
 var root=Vector3.RIGHT*thread_width
 for axis in [root,Vector3.BACK*thread_width]:
  for j in 5:
   var v=j*.25
   var q=base.lerp(end,v)
   q.y+=.007*(1.-v)
   q.z+=sin(v*PI)*.006
   var reach=[.421,.267,.477,.567,.249][j]
   var coord=Vector2(u,1.+v*l/size.y)
   var ink=Color(lerpf(.63,1.,v),1.,tint)
   var n=x.size()
   set_point(q-axis*reach,coord,ink)
   set_point(q+axis*reach,coord,ink)
   if j:edge(n-2,n-1,n,n+1)

func fringe():
 var groups=roundi(size.x*62)
 for i in groups:
  var u=(i+.5)/groups
  var length=rng.randf_range(.082,.153)
  var shade=rng.randf_range(.213,.91)
  if i%5==0:length*=1.31
  if absf(u-repair)<.078:length*=.41
  if i%21==4:continue
  tassel(u,length,.013,shade)
  tassel(u+.005,length*rng.randf_range(.59,1.27),.006,.76*shade)

func fasten():
 var r=room
 var top=pos+UP*(size.y*.5+.084)
 var rod=r.mat("694325","wood_table_001")
 var iron=r.mat("533d2a","brown_leather",.0,.42)
 var brass=r.mat("927348","brown_leather",.0,.56)
 r.beam(rod,top-across*size.x*.579,top+across*size.x*.579,.053)
 for i in range(pins+1):
  var u=float(i)/pins
  var stem=frame*form(u,.0)
  var end=top+across*(stem-top).dot(across)
  var hook=r.put(brass,end,Vector3(.047,.093,.047),"ring")
  hook.rotation=Vector3(.0,angle,PI*.5)
  for delta in [-1.,1.]:
   r.beam(iron,stem-UP*.023+toward*delta*.007,end-UP*.032+toward*.019*delta,.017)
  r.put(brass,stem-UP*.013+toward*.011,Vector3(.025,.029,.024),"orb")
 for side in [-1.,1.]:
  var grip=top+across*side*size.x*.534
  var last=top+across*side*size.x*.593
  r.beam(brass,grip-across*side*.036,last,.062)
  r.put(brass,last,Vector3(.083,.104,.082),"orb")
  r.beam(iron,grip,hang[0 if side<0 else 1],.029)
  r.put(iron,hang[0 if side<0 else 1],Vector3(.113,.137,.109),"orb")
  for off in [-.044,.031]:
   var p=grip+across*off
   r.beam(iron,p-across*.012,p+across*.012,.084)

func make_mesh(n):
 var material=ShaderMaterial.new()
 var crane=n==2
 var earlier=n<3 and (crane or "--old-weaving" in OS.get_cmdline_user_args())
 material.shader=preload("res://loom.gdshader")
 material.set_shader_parameter("warp",preload("res://nap.png"))
 material.set_shader_parameter("scene",preload("res://brocade.png") if earlier else preload("res://needlework.png"))
 var area=Vector4(.004+.5*n,.005,.492,.989)
 if earlier:area=Vector4([.007,.343,.675][n],.004,.318,.991)
 if n==3:
  material.set_shader_parameter("scene",preload("res://homecoming.png"))
  area=Vector4(.001,.001,.998,.998)
 material.set_shader_parameter("framing",area)
 material.set_shader_parameter("seed",roll)
 room.air.arras.append(material)
 var data=[]
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX]=x
 data[Mesh.ARRAY_TEX_UV]=uv
 data[Mesh.ARRAY_COLOR]=c
 data[Mesh.ARRAY_INDEX]=indices
 var weave=ArrayMesh.new()
 weave.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 var tool=SurfaceTool.new()
 tool.create_from(weave,0)
 tool.generate_normals()
 var node=MeshInstance3D.new()
 node.mesh=tool.commit()
 node.material_override=material
 node.transform=frame
 room.add_child(node)

func suspend(r,n,p,width,height,yaw):
 room=r
 pos=p
 size=Vector2(width,height)
 angle=yaw
 rng.seed=841+n*119
 roll=rng.randf_range(.118,TAU)
 bias=[-.025,.027,.058,-.063][n]
 repair=[.163,.809,.362,.247][n]
 pins=[6,7,5,7][n]
 frame=Transform3D(Basis(UP,angle),pos+UP*size.y*.5)
 across=frame.basis.x
 toward=frame.basis.z
 if n==3:
  hang=[]
  for side in [-1.,1.]:
   var tie=pos+across*width*side*.534
   tie.z=5.501
   tie.y+=height*.5+.205
   hang.append(tie)
 elif n==2:
  hang=[Vector3(2.646,4.171,p.z-width*.51),Vector3(2.646,4.171,p.z+width*.51)]
 else:
  var vault=preload("res://vault.gd").new()
  hang=[]
  for side in [-1.,1.]:
   var tie=p+across*width*side*.51-toward*.063
   tie.y=vault.height_at(tie.x,tie.z)+.016
   hang.append(tie)
 surface()
 fringe()
 if n<2 and "--objects" in OS.get_cmdline_user_args():
  # Loom displacement in Y is non-negative even at peak gust.
  var lowest=pos.y
  for v in x:lowest=minf(lowest,(frame*v).y)
  var space=10.
  var roof=preload("res://vault.gd").new()
  for i in 141:
   var tip=pos+across*width*.593*(i/70.-1.)
   var top=tip.y+size.y*.5+.084+.052
   space=minf(space,roof.height_at(tip.x+signf(tip.x)*.046,tip.z+.05)-top)
  print("HANGING ",n," under ",lowest," above ",space)
 fasten()
 make_mesh(n)
