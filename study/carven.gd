extends RefCounted
# Ahead-of-time swept curves and board profiles in a shared frame.
# Use the engine's packed type headers. No object or script decoding.
const NAME="res://swallow.oak"
var raw:PackedByteArray
var cursor=0
var beams=[]

func spans(count,dim):
 var bytes=var_to_bytes(PackedVector3Array() if dim==3 else PackedVector2Array())
 bytes.encode_u32(4,count)
 var end=cursor+4*dim*count
 bytes.append_array(raw.slice(cursor,end))
 cursor=end
 return bytes_to_var(bytes)

func build(r,source=NAME,finish=null,pose=Transform3D.IDENTITY):
 var file=FileAccess.open(source,FileAccess.READ)
 if !file:return false
 var version=file.get_buffer(4).get_string_from_ascii()
 if version not in ["OAK1","OAK3"]:return false
 var outdoor=version=="OAK3"
 var n=file.get_32()
 if n<128 or n>32*1024*1024:return false
 raw=file.get_buffer(file.get_length()-8).decompress(n,FileAccess.COMPRESSION_ZSTD)
 if raw.size()!=n:return false
 var m=finish
 if !m:
  m=ShaderMaterial.new()
  m.shader=preload("res://carven.gdshader")
  r.air.joinery.append(m)
  m.set_shader_parameter("frieze",preload("res://swallows.png"))
  m.set_shader_parameter("wear",preload("res://brown_leather.jpg"))
  m.set_shader_parameter("mill",preload("res://rusty_iron_02_diff_1k.jpg"))
  m.set_shader_parameter("forge",preload("res://rusty_iron_02_arm_1k.jpg"))
  m.set_shader_parameter("pits",preload("res://rusty_iron_02_nor_gl_1k.jpg"))
 var groups=raw.decode_u32(0)
 if !groups or groups>32:return false
 cursor=4
 for i in groups:
  if cursor+8>n:return false
  var count=raw.decode_u32(cursor)
  var ni=raw.decode_u32(cursor+4)
  cursor+=8
  if count<3 or !ni or ni%3 or cursor+count*(48 if outdoor else 40)+ni*4>n:return false
  var arrays=[]
  arrays.resize(Mesh.ARRAY_MAX)
  arrays[Mesh.ARRAY_VERTEX]=spans(count,3)
  arrays[Mesh.ARRAY_NORMAL]=spans(count,3)
  arrays[Mesh.ARRAY_TEX_UV]=spans(count,2)
  arrays[Mesh.ARRAY_TEX_UV2]=spans(count,2)
  if outdoor:
   # Packed custom attributes default to RGBA8_UNORM. The first byte
   # holds sky access, the next seven sample the sun across the valley.
   arrays[Mesh.ARRAY_CUSTOM0]=raw.slice(cursor,cursor+4*count)
   cursor+=4*count
   arrays[Mesh.ARRAY_CUSTOM1]=raw.slice(cursor,cursor+4*count)
   cursor+=4*count
  var end=cursor+ni*4
  arrays[Mesh.ARRAY_INDEX]=raw.slice(cursor,end).to_int32_array()
  cursor=end
  var mesh=ArrayMesh.new()
  preload("res://joinery.gd").prepare(arrays,mesh,source,i,pose)
  mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
  if mesh.get_surface_count()!=1:return false
  beams.append(mesh)
 if cursor!=raw.size():return false
 for mesh in beams:
  var ob=MeshInstance3D.new()
  ob.transform=pose
  ob.mesh=mesh
  ob.material_override=m
  r.add_child(ob)
 return true
