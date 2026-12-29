extends RefCounted
# Keep fixed geometry, never a node, actor, live material, viewport or
# camera. Reattach to this room before its ordinary batching, lighting and
# collision pass. Source builds still work with the whole file removed.
const FILE="res://stonework.res"
const VERSION=1
var capture:Callable
var data={}
var seen=false
var loaded=PackedStringArray()

func read(path=FILE):
 seen=true
 if capture.is_valid() or "--fresh-meshes" in OS.get_cmdline_user_args():return
 if !FileAccess.file_exists(path) or !FileAccess.file_exists(path+".sha256"):return
 var expected=FileAccess.get_file_as_string(path+".sha256").strip_edges()
 if expected.length()!=64 or FileAccess.get_sha256(path)!=expected:return
 var stone=ResourceLoader.load(path,"Resource",ResourceLoader.CACHE_MODE_IGNORE)
 if !stone or stone.get_meta("format",0)!=VERSION:return
 if stone.get_meta("engine",0)!=Engine.get_version_info().hex:return
 var drafts=stone.get_meta("plans",{})
 if drafts is Dictionary:data=drafts

func fit(room,key,script,mats,construct):
 if !seen:read()
 var stamp=FileAccess.get_sha256(script.resource_path)
 var first=room.get_child_count()
 if !stamp.is_empty() and data.has(key):
  var page=data[key]
  if page[0]==stamp and page[1]==mats.size():
   for row in page[2]:
    var ob:MeshInstance3D
    var mat=mats[row[1]]
    # The actual turned and spherical levels of detail were already
    # chosen when the source pieces were fitted.
    if row[0] is String:
     ob=room.put(mat,Vector3.ZERO,Vector3.ONE*.05,row[0])
    else:
     ob=MeshInstance3D.new()
     ob.mesh=row[0]
     ob.material_override=mat
     room.add_child(ob)
    ob.transform=row[2]
    ob.cast_shadow=row[3]
   loaded.append(key)
   return
 construct.call()
 if capture.is_valid():capture.call(room,key,stamp,mats,first)
