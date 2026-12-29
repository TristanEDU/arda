extends RefCounted
## Preserve the actual book placement, curved backs and roll diameters in
## light depth maps. The viewer keeps the full mesh and its original lights.
var groups={}
var caster=SurfaceTool.new()

func _init():
 caster.begin(Mesh.PRIMITIVE_TRIANGLES)

func face(a,b,c,d):
 for p in [a,b,c,c,d,a]:caster.add_vertex(p)

# Extrude a closed cross section across the width of a volume or roll.
func sweep(outline,span):
 var n=outline.size()
 for i in n:
  var a=outline[i]
  var b=outline[(i+1)%n]
  face(a-span,b-span,b+span,a+span)
  if i>0 and i<n-1:
   for s in [-span,span]:
    for p in [outline[0],a,b]:caster.add_vertex(p+s)

func book(origin,axes,w,h,d):
 var profile=[Vector3(0,-h*.5,-d*.5)]
 for i in 7:
  var t=(i/6.-.5)*PI
  profile.append(Vector3(0,sin(t)*h*.512,d*.5+.28*h*cos(t)-.002))
 profile.append(Vector3(0,h*.5,-d*.5))
 var points=[]
 for q in profile:points.append(origin+axes*q)
 sweep(points,axes.x*w*.5)

func roll(origin,edge,side,width):
 var points=[]
 for i in 12:
  var a=i*TAU/12.
  points.append(origin+.036*(Vector3.UP*cos(a)+side*sin(a)))
 sweep(points,edge*width*.5)

func leaf(p,a,b,turn):
 face(p-a-b,p+a-b,p+a+b+Vector3.UP*turn,p-a+b)

# Keep each stack and its papers under the same lamps. Combining them
# across opposite walls can drop both writing lights from the GPU list.
func surface(p):
 var key=preload("res://lamplight.gd").partition(p)
 if !groups.has(key):
  var builder=SurfaceTool.new()
  builder.begin(Mesh.PRIMITIVE_TRIANGLES)
  groups[key]=builder
 return groups[key]

func install(room,material):
 var drawn=[]
 for builder in groups.values():
  builder.index()
  var volume=MeshInstance3D.new()
  volume.material_override=material
  volume.mesh=builder.commit()
  room.add_child(volume)
  drawn.append(volume)
 groups.clear()
 if room.cinema or "--bake" in OS.get_cmdline_user_args() or "--full-casters" in OS.get_cmdline_user_args():return
 caster.index()
 var depth=MeshInstance3D.new()
 depth.mesh=caster.commit()
 var plain=StandardMaterial3D.new()
 plain.cull_mode=BaseMaterial3D.CULL_DISABLED
 depth.material_override=plain
 depth.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
 room.add_child(depth)
 for actual in drawn:actual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 caster=null
