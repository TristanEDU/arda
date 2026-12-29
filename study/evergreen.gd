extends RefCounted

# A stand of tapering radial boughs, one mesh per tree shape.
var groups=[]
var molds=[]
var trunks=[]
var rng=RandomNumberGenerator.new()
var material

func _init():
 rng.seed=40311
 material=ShaderMaterial.new()
 material.shader=preload("res://wind.gdshader")
 material.set_shader_parameter("spruce",preload("res://spruce.png"))
 for i in 4:
  molds.append(form())
  groups.append([])

func form():
 var tool=SurfaceTool.new()
 tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 var width=rng.randf_range(.127,.208)
 var ox=rng.randf_range(-.009,.009)
 var hue=Color("947c59").lerp(Color("9bbcaa"),rng.randf())
 for j in range(57):
  var h=.137+.853*(j+rng.randf_range(-.46,.45))/57.
  var p=Vector3(h*ox,h,0.)
  var theta=j*2.401+rng.randf_range(-.28,.28)
  var d=Vector3(cos(theta),0,sin(theta))
  var ortho=Vector3(-d.z,0,d.x)
  var reach=pow(1.-h*.886,.738)*width*rng.randf_range(.72,1.42)
  var tip=p+d*reach-Vector3.UP*(reach*rng.randf_range(.25,.963))
  var spread=ortho*reach*rng.randf_range(.36,.716)
  var sub=Vector2(rng.randi_range(0,1),rng.randi_range(0,1))*.5
  var tone=hue*rng.randf_range(.693,1.21)
  for k in [0,1,3,0,3,2,2,3,5,2,5,4]:
   var x=(float(k%2)-.5)*2.
   var y=floorf(float(k)*.5)*.5
   var lift=sin(y*PI)*reach*.066+.01*x*sin(theta)
   var q=p.lerp(tip,y)+spread*x+Vector3.UP*lift
   var normal=(d*(y-.1)+ortho*.54*x+Vector3.UP).normalized()
   tool.set_normal(normal)
   tool.set_color(tone*(.56+.57*y))
   tool.set_uv(sub+Vector2(.25+.249*x,.497-y*.494))
   tool.add_vertex(q)
 return tool.commit()

func tree(p,h):
 var t=Transform3D(Basis(Vector3.UP,rng.randf_range(-PI,PI)).scaled(Vector3(h,h,h)),p)
 groups[rng.randi_range(0,3)].append(t)
 trunks.append(Transform3D(Basis.from_scale(Vector3(h*.016,h*.96,h*.016)),p+Vector3(h*.003,h*.463,0)))

func finish(room):
 for i in groups.size()+1:
  var wood=i==groups.size()
  var transforms=trunks if wood else groups[i]
  if transforms.is_empty():continue
  var row=MultiMeshInstance3D.new()
  var forest=MultiMesh.new()
  forest.transform_format=MultiMesh.TRANSFORM_3D
  forest.mesh=room.meshes.rod if wood else molds[i]
  forest.instance_count=transforms.size()
  for j in transforms.size():forest.set_instance_transform(j,transforms[j])
  row.multimesh=forest
  row.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  row.material_override=room.dark if wood else material
  room.add_child(row)
