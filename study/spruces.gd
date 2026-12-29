extends RefCounted
# Hanging, layered boughs. Keep the branches physically attached to the
# trunk, including in wind. The tree has the same shape from the balcony
# and through the glass. Batches follow the hillside so the lens can cull.
var material
var rng=RandomNumberGenerator.new()
var molds=[]
var groups={}

func _init():
 rng.seed=40311
 for i in 5:molds.append(crown(i))

func crown(species):
 var tool=SurfaceTool.new()
 tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 var spread=[.201,.154,.231,.141,.192][species]
 var base=[.172,.083,.201,.107,.084][species]
 var tiers=[16,15,13,17,17][species]
 var tint=Color(["9ead8b","8cadb9","e5c88a","b4bda2","a7b089"][species])
 var tilt=rng.randf_range(-.007,.007)
 var start=0
 for k in tiers:
  var age=(k+.0)/tiers
  var h=lerpf(base,1.,age)
  var deck=rng.randf_range(.87,1.116)
  var radius=spread*deck*pow(1.-age,.698)*(.793+.21*smoothstep(.0,.126,age))
  var next=rng.randf_range(-PI,PI)
  var limbs=8 if age<.67 else (6 if age<.875 else 5)
  for branch in limbs:
   var theta=next+TAU*(branch+rng.randf_range(-.192,.192))/limbs
   var d=Vector3(cos(theta),0,sin(theta))
   var ortho=Vector3(-d.z,.0,d.x)
   var reach=radius*rng.randf_range(.78,1.24)
   var arch=reach*rng.randf_range(.266,.717)
   var rise=smoothstep(.52,1.,age)*.053
   var p=Vector3(tilt*h*h,h+rng.randf_range(-.027,.026),.0)
   var breadth=reach*rng.randf_range(.412,.613)
   var twist=rng.randf_range(-.27,.27)
   var pattern=[0,2,2,3,1][(branch+species+k)%5]
   var sub=Vector2(pattern%2,floori(pattern/2.))*.5
   var shade=tint*(.53+.264*age+.219*rng.randf())
   # Each side hangs from its curved midrib. Retain the needle shapes
   # beyond the tip, including a little vertical lift on new growth.
   for j in 3:
    var y=j*.5
    var lift=rise*y-arch*smoothstep(.0,.96,y)+reach*(.067*y+.083*sin(2.*PI*y))
    var axis=p+d*(reach*(y*1.062-.062))+Vector3.UP*lift
    for i in 3:
     var x=i-1.
     var hang=(.75+.173*y+twist*x)*breadth*abs(x)
     var point=axis+ortho*breadth*x-Vector3.UP*hang
     var n=(d*(.21+.59*y)+ortho*(x*.836)+Vector3.UP*.757).normalized()
     tool.set_normal(n)
     tool.set_color(shade*(.443+.656*y+.134*age)*(1.-.087*abs(x)))
     tool.set_uv(sub+Vector2(.25+.248*x,.498-y*.496))
     tool.add_vertex(point)
   for j in 2:
    for i in 2:
     for offset in [0,3,1,3,4,1]:tool.add_index(start+j*3+i+offset)
   start+=9
 # Inner, drooping shoots grow behind the larger branches. Three
 # inward-curved sprays turn with the stem, with no camera-facing axis.
 for row in 3:
  var axis=Vector3.RIGHT.rotated(Vector3.UP,row*PI/3.+.14*species)
  var normal=axis.cross(Vector3.UP)
  var thick=spread*.92
  var variant=[2,2,1,0,1][species]
  for j in 6:
   var u=float(j)*.2
   for i in 3:
    var h=float(i-1)
    var ragged=thick*h*rng.randf_range(.932,1.083)
    var point=Vector3.UP*u+axis*ragged+normal*absf(ragged)*(.22-.438*u)
    tool.set_normal((normal*.534+axis*h+Vector3.UP*(u+.421)).normalized())
    tool.set_color(tint*(.57+.524*u))
    tool.set_uv(Vector2(2.+(variant+.5+.495*h)*.25,.986-.974*u))
    tool.add_vertex(point)
  for j in 5:
   for i in 2:
    for offset in [0,3,1,3,4,1]:tool.add_index(start+j*3+i+offset)
  start+=18
 return tool.commit()

func tree(p,h):
 var key=Vector2i(floori(atan2(p.z,p.x)*3.6),rng.randi_range(0,molds.size()-1))
 if !groups.has(key):groups[key]=[]
 var angle=rng.randf_range(-PI,PI)
 var width=h*rng.randf_range(.819,1.179)
 groups[key].append(Transform3D(Basis(Vector3.UP,angle).scaled(Vector3(width,h,width)),p))

func grove(room,shape,stems,wood):
 var row=MultiMeshInstance3D.new()
 var forest=MultiMesh.new()
 forest.transform_format=MultiMesh.TRANSFORM_3D
 forest.mesh=shape
 forest.instance_count=stems.size()
 for i in stems.size():forest.set_instance_transform(i,stems[i])
 row.multimesh=forest
 row.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 row.material_override=wood
 row.layers=8
 room.add_child(row)

func finish(room):
 var stems={}
 for key in groups:
  grove(room,molds[key.y],groups[key],material)
  if !stems.has(key.x):stems[key.x]=[]
  stems[key.x].append_array(groups[key])
 var column=CylinderMesh.new()
 column.top_radius=.002
 column.bottom_radius=.014
 column.radial_segments=7
 column.height=.989
 column.rings=1
 var wood=ArrayMesh.new()
 var data=column.get_mesh_arrays()
 var v=data[Mesh.ARRAY_VERTEX]
 for i in v.size():v[i].y+=.479
 data[Mesh.ARRAY_VERTEX]=v
 wood.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 for i in stems:grove(room,wood,stems[i],room.dark)
