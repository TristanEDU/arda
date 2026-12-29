extends RefCounted
# Orthographic details on real surfaces. Rectangles specify the portion of each
# museum photograph occupied by the object, excluding the studio backdrop.
const CROP={
 445311:Rect2(.072,.047,.856,.899),
 447633:Rect2(.101,.32,.79,.36),
 448934:Rect2(.092,.2,.804,.62),
 468561:Rect2(.054,.046,.889,.9),
 467520:Rect2(.044,.046,.908,.908),
 475399:Rect2(.044,.046,.908,.908)
}
var r
var materials={}
func inset(id,pos,size,angles,tint="ffffff"):
 var instance=MeshInstance3D.new()
 var quad=QuadMesh.new()
 quad.size=size
 var key=str([id,tint])
 if !materials.has(key):
  var m=StandardMaterial3D.new()
  m.albedo_texture=load("res://heritage/%s.jpg"%id)
  m.albedo_color=Color(tint)
  m.roughness=.88
  m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
  m.cull_mode=BaseMaterial3D.CULL_DISABLED
  var crop=CROP[id]
  m.uv1_scale=Vector3(crop.size.x,crop.size.y,1.)
  m.uv1_offset=Vector3(crop.position.x,crop.position.y,0.)
  materials[key]=m
 instance.mesh=quad
 instance.material_override=materials[key]
 instance.position=pos
 instance.rotation=angles
 r.add_child(instance)
 return instance

func vine(p,n):
 var prev=p
 var sway=randf_range(0,TAU)
 for i in n:
  var next=prev+Vector3(.046*sin(i*.61+sway),-.089,.018*cos(i*.6))
  r.beam(r.dark,prev,next,.012)
  var side=1 if i%2 else -1
  var spin=Vector3(.085*side,-.06,randf_range(-.06,.065))
  var outward=Vector3(randf_range(-.61,.61),randf_range(-.29,.61),1.)
  r.botany.leaf(next,spin,outward,randf_range(.095,.179),randi_range(1,7),.74)
  prev=next

func fit(room):
 r=room
 seed(522)
 preload("res://rug.gd").new().fit(r,CROP[445311])
 for i in 140:
  var p=Vector3(randf_range(-4.48,4.48),.036,randf_range(-5.,4.82))
  if abs(p.x)<1.88 and p.z> -3.4:continue
  var angle=randf_range(0,TAU)
  var size=randf_range(.053,.117)
  var kind=randi_range(4,8)
  var axis=Vector3(cos(angle),0,sin(angle))
  p.y=preload("res://rug.gd").level(p+axis*size*.47)+.045*size
  r.botany.leaf(p,axis,Vector3.UP,size,kind,0.,.71)
 for s in [-1,1]:
  # Hewn buttresses and wood tracery at the edge of the daylight.
  r.put(r.rock,Vector3(s*4.06,2.77,-5.23),Vector3(.38,5.54,.54))
  for y in [.3,.5,3.11,3.4,5.27]:
   r.put(r.rock,Vector3(s*4.06,y,-5.2),Vector3(.53,.134,.7))
  # Leave a full walking lane between the tables and the shelves.
  # The shortest tassel and the longest one both swing over the reader.
  preload("res://arras.gd").new().suspend(r,0 if s<0 else 1,Vector3(s*3.856,3.776 if s<0 else 3.792,-3.997),1.327 if s<0 else 1.376,2.802 if s<0 else 2.765,-s*.874)
  # Keep the window vines independent of the knots in the hanging.
  seed(574+int(s))
  for i in 5:
   vine(Vector3(s*randf_range(2.72,3.82),5.6,-5.06),randi_range(13,29))
  vine(Vector3(s*1.35,4.39,-5.07),randi_range(9,19))
  if s>0:preload("res://arras.gd").new().suspend(r,2,Vector3(2.29,3.057,1.191),1.072,1.762,-PI*.5)

 inset(447633,Vector3(-3.83,2.096,0),Vector2(3.65,.186),Vector3(0,PI/2,0),"ce956e")
