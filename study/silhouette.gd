extends RefCounted
# The main camera sees the complete fittings. Light depth maps share the
# simpler solids below, with no allocation per material or GPU readback.
# Do not use for moving parts, cutouts, the high setting or the offline bake.
var piles={}
var meshes={}
const FIRE=AABB(Vector3(-5.57,-.22,-2.89),Vector3(3.92,4.22,5.78))

func accepts(r,m):
 return m in [r.meshes.box,r.meshes.rod,r.meshes.turned,r.meshes.orb,r.meshes.bead]

func taper(sides):
 if meshes.has(sides):return meshes[sides]
 var mesh=CylinderMesh.new()
 mesh.radial_segments=sides
 mesh.rings=0
 mesh.height=1.
 meshes[sides]=mesh
 return mesh

func globe(sides):
 if meshes.has(-sides):return meshes[-sides]
 var mesh=SphereMesh.new()
 mesh.radial_segments=sides
 mesh.rings=3 if sides<8 else 5
 meshes[-sides]=mesh
 return mesh

func collect(r,m,group):
 var kind=0 if m==r.meshes.box else (1 if m in [r.meshes.rod,r.meshes.turned] else 2)
 var original=m.get_aabb()
 for node in group:
  var tr=node.transform
  var box=tr*original
  var where=box.get_center()
  var size=tr.basis.get_scale().abs()
  var shape=m
  if where.z< -10. or absf(where.x)>9.:continue
  # At room scale the narrowest wire and nail heads are sub-texel.
  if kind==1:
   var radius=maxf(size.x,size.z)
   if radius<.012 and size.y<.4:continue
   shape=taper(5 if radius<.064 else (8 if radius<.188 else 12))
  elif kind==2:
   var diameter=size[size.max_axis_index()]
   if diameter<.034:continue
   shape=globe(6 if diameter<.151 else 10)
  elif size.length()<.039:continue
  # A box that crosses both halves of the room can put an entire bucket
  # in each firelight pass. Keep the actual neighbourhood separate.
  var zone=1 if FIRE.intersects(box) else (2 if where.z< -3.5 else 3)
  var key=[shape,zone]
  if !piles.has(key):piles[key]=[]
  piles[key].append(tr)

func install(room):
 for key in piles:
  var arr=piles[key]
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.mesh=key[0]
  mm.instance_count=arr.size()
  for i in arr.size():mm.set_instance_transform(i,arr[i])
  var shadow=MultiMeshInstance3D.new()
  shadow.multimesh=mm
  shadow.set_meta("near_fire",key[1]==1)
  shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
  room.add_child(shadow)
 piles.clear()
