extends RefCounted
# Stone and treetops lie behind the town. There is no backdrop plane.
func plant(room):
 var file=FileAccess.open_compressed("res://headwaters.rock",FileAccess.READ,FileAccess.COMPRESSION_ZSTD)
 if !file or file.get_buffer(4).get_string_from_ascii()!="DOL2":
  push_error("Rebuild the upper valley with tools/headwaters")
  return
 var stone=ShaderMaterial.new()
 stone.shader=preload("res://cliffs.gdshader")
 stone.set_shader_parameter("rock",preload("res://mossy_rock.jpg"))
 var fir=ShaderMaterial.new()
 fir.shader=preload("res://steep.gdshader")
 fir.set_shader_parameter("canopy",preload("res://larch.png"))
 for material in [stone,stone,stone,fir]:
  var arrays=file.get_var(false)
  if !(arrays is Array) or arrays.size()!=Mesh.ARRAY_MAX:
   push_error("Missing upper valley mesh")
   return
  var patch=MeshInstance3D.new()
  patch.mesh=ArrayMesh.new()
  patch.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
  patch.material_override=material
  patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  room.add_child(patch)
 file.close()
