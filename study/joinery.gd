extends RefCounted
# Four bytes per receiver vertex, in the order cut for each assembly.
# The desktop needs neither a ray tracer nor a second copy of the scene.
const FILES=["winder","swallow","housing","press","herbrail","harvest","crock","harper","lantern","banks","riverpanels","smokebeam","wanderer","traveller","herons","ewer","cuttings","teastand","breakfast","selvage","keystone","songstone","lindens"]
static var castings={}
static var read_once=false

static func read_file():
 var f=FileAccess.open("res://joinery.loom",FileAccess.READ)
 if !f or f.get_length()<16 or f.get_buffer(4).get_string_from_ascii()!="OAK2":return
 var count=f.get_32()
 var bytes=f.get_32()
 if count<1 or count>96 or bytes<16 or bytes>16*1024*1024:return
 var packet=f.get_buffer(f.get_length()-12).decompress(bytes,FileAccess.COMPRESSION_ZSTD)
 if packet.size()!=bytes:return
 var cursor=0
 var result={}
 for i in count:
  if cursor+4>bytes:return
  var n=packet.decode_u32(cursor)
  cursor+=4
  if n<2 or n>51 or cursor+n+4>bytes:return
  var name=packet.slice(cursor,cursor+n).get_string_from_ascii()
  cursor+=n
  var size=packet.decode_u32(cursor)*4
  cursor+=4
  if size<12 or cursor+size>bytes or name in result:return
  result[name]=packet.slice(cursor,cursor+size)
  cursor+=size
 if cursor==bytes:
  castings=result
  print("Using local illumination on ",count," assemblies")

static func prepare(arrays,mesh,source,index,pose):
 var name=source.get_file().get_basename()
 if name not in FILES and name!="library":return
 # Recheck position as well as vertex count, including a piece which
 # has been refitted in a new location.
 var p=pose.origin
 var label=name+"-%d-%d-%d-%d"%[index,roundi(p.x*1000),roundi(p.y*1000),roundi(p.z*1000)]
 var opt=OS.get_cmdline_user_args()
 if "--bake" in opt:
  mesh.set_meta(&"receiver",label)
  return
 if !read_once:
  read_once=true
  if DisplayServer.get_name()!="headless" and "--no-irradiance" not in opt and "--no-joinery" not in opt and FileAccess.file_exists("res://joinery.loom"):
   read_file()
 if castings.has(label) and castings[label].size()==4*arrays[Mesh.ARRAY_VERTEX].size():
  arrays[Mesh.ARRAY_CUSTOM0]=castings[label]
