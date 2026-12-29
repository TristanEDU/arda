extends RefCounted

# Mobile sends up to eight omnidirectional lights to each instance. The
# first eight intersecting volumes can miss a candle beside a book.
# Give oversized batches local bounds and reject weaker lights explicitly.
const GROUPS=14
const MASK=((1<<GROUPS)-1)<<6
const MAX_ACTIVE=8
var channels=[]

static func partition(p):
 var row=0 if p.z < -2.25 else 1 if p.z < 2.25 else 2
 var aisle=0 if p.x < -2.37 else 1 if p.x < 2.37 else 2
 return row*3+aisle

func install(r):
 # Pair neighbouring sources. Bits 1 through 6 are already in use by
 # the room, environment capture and local shadows.
 var pool=[]
 for lamp in r.lamps:pool.append(lamp[0])
 pool.append(r.cedar.lamp)
 for i in GROUPS:
  if pool.is_empty():break
  var left=GROUPS-i
  var count=ceili(float(pool.size())/left)
  var origin=pool.pop_front()
  var centre=origin.global_position
  var bit=1<<(6+i)
  var match_group=[]
  pool.sort_custom(func(a,b):return a.global_position.distance_squared_to(centre)<b.global_position.distance_squared_to(centre))
  for j in count:
   var light=origin if !j else pool.pop_front()
   var rad=light.omni_range
   var pos=light.global_position
   var reach=Vector3.ONE*rad
   # Preserve ordinary objects and the stone. Bit six tags a caster,
   # never a receiver, even on a mesh that also has a local channel.
   light.light_cull_mask=31|bit
   match_group.append([pos,rad*rad,light.light_energy,AABB(pos-reach,2.*reach)])
  channels.append([bit,match_group])
 for node in r.find_children("*","GeometryInstance3D",true,false):
  if node.is_queued_for_deletion() or node.layers!=1:continue
  if !(node is MeshInstance3D or node is MultiMeshInstance3D):continue
  if node.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:continue
  var box=node.global_transform*node.get_aabb()
  if box.end.z< -9. or box.position.y>7.2 or box.end.y< -1.:continue
  # Include the drawer light even when the drawer is closed. Opening a
  # drawer must not evict a source from a neighbouring object.
  var mask=selection(box.grow(.042))
  if mask!=1:node.layers=mask

func selection(box):
 var rows=[]
 var hits=0
 # Count overlapping light boxes conservatively. Rank by falloff to
 # the nearest point of the actual receiver, using a finite source size.
 for group in channels:
  var weight=.0
  var count=0
  for lamp in group[1]:
   if !box.intersects(lamp[3]):continue
   count+=1
   var c=lamp[0]
   var sq=c.distance_squared_to(c.clamp(box.position,box.end))
   var blend=maxf(.0,1.-sq/lamp[1])
   weight+=lamp[2]*blend*blend/(.385+sq)
  if count:
   rows.append([weight,count,group[0]])
   hits+=count
 if hits<=MAX_ACTIVE:return 1
 rows.sort_custom(func(a,b):return a[0]>b[0])
 var mask=0
 var left=MAX_ACTIVE
 for row in rows:
  if row[1]>left:continue
  mask|=row[2]
  left-=row[1]
  if !left:break
 return mask if mask else 1
