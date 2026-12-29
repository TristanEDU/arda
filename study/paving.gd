extends RefCounted
# Each paver has its own rounded, chipped arris. Retain the established
# joint positions and sill height so steps, leaves and pots keep contact.
var trowel=SurfaceTool.new()
var n=0
var rng=RandomNumberGenerator.new()

func flag(mid,light,x=.411,z=.370,inside=false):
 var fall=rng.randf_range(.003,.009)
 var lay=rng.randf_range(-.0013,.0012)
 var pale=rng.randf_range(.782,.934) if light else rng.randf_range(.54,.687)
 var origin=Vector2(rng.randf(),rng.randf())
 var corners=[Vector3(-x,0,-z),Vector3(x,0,-z),Vector3(x,0,z),Vector3(-x,0,z)]
 var begin=n
 var count=10 if inside else 15
 # Four rings from the mortar joint through the broken arris to the
 # level face. Neighbouring faces catch the light at different angles.
 var cuts=[]
 var mend=preload("res://fracture.gd").piece(mid) if inside else 0
 var edge_points=[]
 for i in count*4:
  var grit=pow(rng.randf(),5.)*.0087
  if inside:
   grit*=1.36
   if i%count==0:grit+=.006+rng.randf()*.014
  cuts.append(grit)
 for ring in 4:
  for wall in 4:
   var from=corners[wall]
   var to=corners[(wall+1)%4]
   var outward=Vector3.UP.cross((to-from).normalized())
   for i in count:
    var k=wall*count+i
    var u=float(i)/count
    var nick=cuts[k]
    var p=from.lerp(to,u)
    var edge=p.normalized() if i==0 else outward
    var inner=[.001,.0016,fall*.77,fall+.0076][ring]+nick
    p-=edge*inner
    p.y=[-.037,-.011,-.0017,.0017][ring]+lay-nick*[.6,1.,.43,.0][ring]
    var normal=Vector3.UP.lerp(edge,[1.,.93,.54,.0][ring]).normalized()
    trowel.set_normal(normal)
    trowel.set_uv(origin+Vector2(mid.x+p.x,mid.z+p.z)*.491)
    trowel.set_color(Color(pale,[.0,.18,.69,1.][ring],.5-lay*274.,1.))
    if mend and ring==3:edge_points.append(mid+p)
    trowel.add_vertex(mid+p)
    if ring>0:
     var next=n+1 if k+1<4*count else n-k
     for v in [n,next-4*count,next,next-4*count,n,n-4*count]:trowel.add_index(v)
    n+=1
 if mend:
  n=preload("res://fracture.gd").new().fit(mend,trowel,edge_points,begin+12*count,n,origin,Color(pale,1.,.5-lay*274.))
  return
 trowel.set_normal(Vector3.UP)
 trowel.set_uv(origin+Vector2(mid.x,mid.z)*.491)
 trowel.set_color(Color(pale,1.,.5-lay*274.,1.))
 trowel.add_vertex(mid+Vector3.UP*(lay+.0017))
 for k in count*4:
  for v in [n,begin+12*count+k,begin+12*count+(k+1)%(4*count)]:trowel.add_index(v)
 n+=1

func lay(room):
 rng.seed=76594
 trowel.begin(Mesh.PRIMITIVE_TRIANGLES)
 for ix in 10:
  for iz in 4:
   var mid=Vector3((ix-4.5)*.827,.0,-5.828-iz*.745)
   flag(mid,randf()<.69)
 var tile=ShaderMaterial.new()
 tile.shader=preload("res://paving.gdshader")
 tile.set_shader_parameter("face",preload("res://medieval_blocks_03.jpg"))
 tile.set_shader_parameter("grain",preload("res://medieval_blocks_03_normal.jpg"))
 tile.set_shader_parameter("lichen",preload("res://mossy_rock.jpg"))
 tile.set_shader_parameter("skyline",preload("res://high-pass.png"))
 var run=MeshInstance3D.new()
 run.mesh=trowel.commit()
 run.name="Limestone gallery"
 run.material_override=tile
 room.air.pavers=tile
 room.add_child(run)

# Keep the long wearing faces level with the old floor under furniture.
# Variation in the running bond comes from stones of several lengths,
# including the two half flags by the fire where the floor was mended.
func interior(room,mat):
 rng.seed=135713
 # Packed lime and fines finish just below the chipped stone. A
 # recessed black bed made all the joints read as empty gaps.
 var joint=room.mat("716458","mossy_rock")
 room.put(joint,Vector3(0,-.0504,.045),Vector3(10.83,.094,10.971))
 # Whole stones share batches with their neighbours, leaving each
 # chipped edge intact and within reach of the sconces above it.
 var courses={}
 var north=-5.452
 var rows=[.822,.739,.931,.72,.846,.713,.826,.796,.664,.842,.883,.731,.763,.713]
 for height in rows:
  var row=north+height*.5
  var left=-5.41
  var course=0
  while left<5.4:
   var length=rng.randf_range(.839,1.482)
   if course==0:length=rng.randf_range(.442,1.216)
   if left< -3.34 and left> -4.46 and row> -.13 and row<.81:
    length=.601
   if left+length>5.01:length=5.41-left
   var mid=Vector3(left+length*.5,.0008,row)
   var key=preload("res://lamplight.gd").partition(mid)
   if !courses.has(key):
    var tool=SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    courses[key]=[tool,0]
   trowel=courses[key][0]
   n=courses[key][1]
   flag(mid,rng.randf()>.31,length*.5-.002,height*.5-.002,true)
   courses[key][1]=n
   left+=length
   course+=1
  north+=height
 for key in courses:
  var face=MeshInstance3D.new()
  face.mesh=courses[key][0].commit()
  face.name="Worn flags "+str(key)
  face.material_override=mat
  room.add_child(face)
