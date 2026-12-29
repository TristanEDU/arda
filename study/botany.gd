extends RefCounted
# Folded, midribbed leaves. Their stalks stay attached to the tendril or twig.
var r
var rng=RandomNumberGenerator.new()
var material
var boughs
var crowns
var leaf_mesh
var groups={}

func begin(room):
 r=room
 rng.seed=63417
 material=ShaderMaterial.new()
 material.shader=preload("res://leaves.gdshader")
 material.set_shader_parameter("atlas",load("res://ivy.png"))
 crowns=material.duplicate()
 crowns.set_shader_parameter("atlas",preload("res://acer.png"))
 crowns.set_shader_parameter("tile",.331)
 crowns.set_shader_parameter("canopy",true)
 boughs=material.duplicate()
 boughs.set_shader_parameter("atlas",preload("res://understory.png"))
 boughs.set_shader_parameter("tile",.242)
 var shape=SurfaceTool.new()
 shape.begin(Mesh.PRIMITIVE_TRIANGLES)
 for x in 4:
  for y in 3:
   for offset in [Vector2(0,0),Vector2(0,1),Vector2(1,0),Vector2(1,0),Vector2(0,1),Vector2(1,1)]:
    var u=(x+offset.x)*.25
    var v=(y+offset.y)/3.
    var s=u-.5
    var p=Vector3(s,-v,.11*absf(s)+.10*sin(v*PI)-.12*v*v-.04*cos(21.*s)*v)
    shape.set_uv(Vector2(u,v))
    shape.set_normal(Vector3(-s*.38,(.33*cos(v*PI)-.23*v),1.).normalized())
    shape.add_vertex(p)
 shape.index()
 leaf_mesh=shape.commit()

func leaf(origin,axis,n,size,idx,wind=1.,brightness=1.):
 var y=-axis.normalized()
 var x=y.cross(n).normalized()
 if x.length_squared()<.5:x=y.cross(Vector3.RIGHT).normalized()
 var z=x.cross(y).normalized()
 var turn=Basis(x,y,z)
 var key=0 if origin.z> -6. else (1 if origin.z> -9. else (2 if origin.x<0 else 3))
 var span=3
 if idx>=25:
  idx-=25
  key=8 if origin.x<.0 else 9
 elif idx>=9:
  span=4
  key+=4
  idx-=9
 # Ivy along the hearth needs firelight, even if the maple beyond the
 # arches has identical geometry. The second component sorts by region.
 key=Vector2i(key,preload("res://lamplight.gd").partition(origin) if key in [0,4] else -1)
 if !groups.has(key):groups[key]=[]
 var hue=Color((float(idx%span)+.5)/span,(floorf(float(idx)/span)+.5)/span,wind,brightness)
 var frame=Transform3D(turn*Basis.from_scale(Vector3(size*rng.randf_range(.84,1.13),size,size)),origin)
 groups[key].append([frame,hue])

func terrace():
 preload("res://runner.gd").new().train(self)
 for edge in [-1.,1.]:
  var crown=preload("res://maple.gd").new()
  var before=rng.state
  crown.begin(self,Vector3(6.179*edge,-8.34,-12.23-(edge+1.)*1.718),edge,10.72+edge*1.569)
  rng.state=before
  for i in 35:
   var spot=Vector3(edge*rng.randf_range(.62,3.84),.008,-rng.randf_range(5.7,8.09))
   leaf(spot,Vector3(cos(i),0,sin(i)),Vector3.UP,rng.randf_range(.06,.118),rng.randi_range(4,8),0.,.84)

func finish():
 terrace()
 for key in groups:
  var items=groups[key]
  var kind=key.x
  var patch=MultiMeshInstance3D.new()
  patch.multimesh=MultiMesh.new()
  patch.multimesh.transform_format=MultiMesh.TRANSFORM_3D
  patch.multimesh.use_custom_data=true
  patch.multimesh.mesh=leaf_mesh
  patch.multimesh.instance_count=items.size()
  patch.material_override=crowns if kind>=8 else (boughs if kind>=4 else material)
  if kind>=8 or kind%4>=2:patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  for i in items.size():
   patch.multimesh.set_instance_transform(i,items[i][0])
   patch.multimesh.set_instance_custom_data(i,items[i][1])
  r.add_child(patch)
 groups.clear()
