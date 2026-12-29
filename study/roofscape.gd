extends RefCounted
# Beyond the waterfall. Buildings follow the two cliff contours. No textures
# contain the village. Stairways, gables, colonnades and parapets have depth.
var room
var rng=RandomNumberGenerator.new()
var stucco
var ashlar
var pale
var gold
var shadow
var bronze
var tar
var windows
var roofs=[]
var piles={}

func piece(m,p,dims,yaw=0.,bank=0.,kind="box"):
 var key=[m,kind]
 if !piles.has(key):piles[key]=[]
 var basis=Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,bank)
 piles[key].append(Transform3D(basis*Basis.from_scale(dims),p))

func beam(m,p,end,size):
 var key=[m,"box"]
 if !piles.has(key):piles[key]=[]
 var basis=Basis(Quaternion(Vector3.UP,p.direction_to(end)))
 piles[key].append(Transform3D(basis*Basis.from_scale(Vector3(size,p.distance_to(end),size)),p.lerp(end,.5)))

func paint(r):
 room=r
 rng.seed=294910
 ashlar=r.mat("d5c195","medieval_blocks_03",.076)
 pale=r.mat("ede4c5","medieval_blocks_03",.21)
 stucco=r.mat("d8ceb0","medieval_blocks_03",.164)
 shadow=r.mat("2d3636")
 bronze=r.mat("934f31","",.009,.27)
 tar=r.mat("422c1e")
 gold=r.mat("bd8c47","",.018,.39)
 for col in ["466975","658277","9f674e","536f65"]:roofs.append(r.mat(col,"wood_table_001",.072))
 windows=r.tower_lights
 # Upper eyries break the silhouette above the cliffs.
 for row in [
    [-17.1,-4.18,-39.9,5,.87,.79],[-29.8,-1.7,-46.3,4,1.03,.18],
    [-23.8,1.44,-52.8,6,.84,1.22],[-31.8,3.27,-57.4,3,.811,.41],
    [-41.1,8.13,-64.7,6,.915,.41],[-27.,5.13,-73.9,4,1.023,1.134],
    [19.32,-3.22,-44.1,5,.84,-.745],[27.,-1.37,-48.3,4,.98,-.42],
    [36.4,2.776,-49.9,5,1.02,-1.28],[22.7,.37,-61.84,7,.88,-1.101],
    [32.2,5.31,-66.8,5,.94,-.57],
    [17.48,-9.72,-28.1,3,.794,-.743],[-19.6,-7.142,-28.6,3,.942,.691]]:
  house(Vector3(row[0],row[1],row[2]),row[3],row[4],row[5])
 preload("res://crossing.gd").new().build(self)
 galleries()
 preload("res://aqueduct.gd").new().build(self)
 cascade()
 lower_river()
 flush()
 # Batch the eastern upper cliffs apart from the lower river.
 var outset=r.get_child_count()
 r.beacons.raise_towers(self)
 flush()
 for idx in range(outset,r.get_child_count()):
  var node=r.get_child(idx)
  if node is GeometryInstance3D:node.layers=8

func flush():
 for key in piles:
  var arr=piles[key]
  var inst=MultiMeshInstance3D.new()
  var pool=MultiMesh.new()
  pool.transform_format=MultiMesh.TRANSFORM_3D
  pool.mesh=room.meshes[key[1]]
  pool.instance_count=arr.size()
  for i in arr.size():pool.set_instance_transform(i,arr[i])
  inst.multimesh=pool
  inst.material_override=key[0]
  inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  room.add_child(inst)
 piles.clear()

func house(start,n,scale,yaw):
 var axis=Vector3.RIGHT.rotated(Vector3.UP,yaw)
 var forward=Vector3.BACK.rotated(Vector3.UP,yaw)
 var pitch=Vector3.UP
 var width=n*1.79*scale
 var depth=3.18*scale
 var tiers=2 if n==4 or n==7 else 1
 var height=(.38+tiers*2.26)*scale
 var base=start+Vector3.UP*.07*scale
 piece(ashlar,start-Vector3.UP*5.,Vector3(width+.51,10.,depth+.85),yaw)
 piece(stucco,base+Vector3.UP*height*.5,Vector3(width,height,depth),yaw)
 var mid=base+forward*(depth*.507)
 var balcony=mid+forward*.681
 var top=base+Vector3.UP*(height+.1)
 var roof=roofs[rng.randi_range(0,roofs.size()-1)]
 for s in [-1.,1.]:
  var x=width*.5*s
  piece(pale,mid+axis*x+pitch*(height*.5-.11),Vector3(.46,height+.22,.52),yaw)
  var pillar=mid+axis*x+forward*.62
  piece(pale,pillar-pitch*4.,Vector3(.683,8.22,1.006),yaw)
  piece(gold,pillar+pitch*height,Vector3(.11,1.121,.11),yaw)
  piece(pale,top+axis*x,Vector3(.29,.27,depth+.81),yaw)
  for k in 3:
   var turn=(.69-.102*k)*s
   var dy=(depth*.39+.28)*(1.-k/2.79)
   var dz=(.341+k*.5)*scale*s
   var tile=top+pitch*dy+forward*dz
   piece(roof,tile,Vector3(.997*scale,.202,width+.53),yaw-PI*.5,-turn)
 # Eaves, dormers, ridge and split gables.
 piece(roof,top+pitch*(depth*.39+.357),Vector3(width+.89,.205,.29),yaw)
 for s in [-1.,1.]:
  var crest=top+pitch*(depth*.39+.277)+axis*s*(width*.5+.211)
  var eave=top+axis*s*(width*.5+.211)
  for signum in [-1.,1.]:beam(tar,crest,eave+forward*signum*depth*.623,.179)
  beam(gold,crest-pitch*.16,crest+pitch*.613,.074)
 for j in n:
  var a=(float(j)-n*.5+.5)*1.79*scale
  var p=mid+axis*a
  for level in tiers:
   var window=p+pitch*(1.11+level*2.26)*scale
   var finish=windows if rng.randf()<.27 else shadow
   for s in [-1.,1.]:
    var pane=window+axis*.215*s*scale
    piece(finish,pane,Vector3(.344*scale,1.06*scale,.165),yaw)
    beam(pale,pane+pitch*.49*scale+axis*.176*s,pane+pitch*.86*scale,.069)
    beam(pale,pane+pitch*.49*scale-axis*.176*s,pane+pitch*.86*scale,.069)
   piece(pale,window-pitch*.565*scale,Vector3(1.19*scale,.145,.36),yaw)
   var left=p+axis*.89*scale+pitch*(1.12+level*2.26)*scale+forward*.952
   piece(pale,left,Vector3(.177,2.26*scale,.174),yaw)
   for side in [-1.,1.]:
    beam(pale,left+pitch*.554*scale,left+pitch*1.068*scale+axis*side*.86*scale,.126)
   if level==tiers-1 and j%3==1:
    var crest=top+axis*a+pitch*1.32+forward*1.26*scale
    piece(pale,crest-pitch*.66,Vector3(1.03,.994,.918),yaw)
    piece(shadow,crest-pitch*.61+forward*.473,Vector3(.332,.619,.012),yaw)
    for s in [-1.,1.]:
     piece(roof,crest+axis*.336*s,Vector3(1.18,.13,1.47),yaw,-s*.889)
 for level in tiers+1:
  var shelf=balcony+pitch*(level*2.26*scale)
  piece(pale,shelf,Vector3(width+.92,.223,1.316),yaw)
  piece(ashlar,shelf-pitch*.164,Vector3(width+.511,.137,1.174),yaw)
  piece(gold,shelf+pitch*.069,Vector3(width+.951,.048,1.367),yaw)
  if level!=tiers:piece(ashlar,shelf+pitch*.536+forward*.477,Vector3(width+.183,.106,.14),yaw)

func galleries():
 for spec in [[Vector3(28.1,-.88,-79.),-.3,50.46,6]]:
  var yaw=-spec[1]
  var distance=spec[2]
  var sections=spec[3]
  var axis=Vector3.RIGHT.rotated(Vector3.UP,yaw)
  var normal=Vector3.BACK.rotated(Vector3.UP,yaw)
  for signum in [-1.,1.]:
   var start=spec[0]+normal*(1.314*signum)
   piece(pale,start+Vector3.UP*.17,Vector3(distance,.187,.316),yaw)
   piece(gold,start+Vector3.UP*.55,Vector3(distance,.036,.267),yaw)
   for i in sections+1:
    var p=start+axis*(distance*i/sections-.5*distance)
    piece(ashlar,p-Vector3.UP*2.21,Vector3(.36,5.66,.47),yaw)
    piece(pale,p-Vector3.UP*4.737,Vector3(.61,.613,.556),yaw)
    piece(pale,p+Vector3.UP*.687,Vector3(.693,.206,.71),yaw)
    for side in [-1.,1.]:
     beam(ashlar,p-Vector3.UP*2.92,p+axis*side*1.83,.234)
    piece(gold,p+Vector3.UP*1.23,Vector3(.076,1.264,.071),yaw)
    piece(windows,p+Vector3.UP*1.764,Vector3(.192,.352,.192),yaw)
   for s in [-1.,1.]:
    var arch=start+axis*(distance*.355*s)
    piece(pale,arch+Vector3.UP*1.484,Vector3(.381,3.319,.386),yaw)
    piece(pale,arch+Vector3.UP*3.173,Vector3(.72,.421,.73),yaw)
    piece(roofs[0],arch+Vector3.UP*4.24,Vector3(1.143,2.162,1.149),yaw,0.,"cap8")
    beam(gold,arch+Vector3.UP*4.76,arch+Vector3.UP*5.622,.056)
    beam(pale,arch+Vector3.UP*2.09,arch-normal*1.318*signum+Vector3.UP*3.31,.235)
    for direction in [-1.,1.]:
     var lane=arch+axis*2.718*direction
     piece(ashlar,lane+Vector3.UP*1.619,Vector3(.133,3.237,.137),yaw)
     beam(pale,arch+Vector3.UP*2.17,lane+Vector3.UP*3.139,.216)
     beam(pale,lane+Vector3.UP*2.17,arch+Vector3.UP*3.139,.216)
    piece(roofs[1],arch-normal*.617*signum+Vector3.UP*3.41,Vector3(1.928,.153,6.127),yaw-PI/2,-.563*signum)
    piece(gold,arch-normal*1.32*signum+Vector3.UP*3.929,Vector3(6.417,.084,.102),yaw)
 # Slender gallery at the far end of the valley. The middle span is kept open.
 for signum in [-1.,1.]:
  var start=Vector3(19.33*signum,-4.1,-67.)
  var axis=Vector3(.88,0,.475*signum)
  var yaw=-.489*signum
  for k in 12:
   var p=start+axis*((k-5.5)*1.55)
   piece(ashlar,p-Vector3.UP*1.27,Vector3(.42,13.61,.56),yaw)
   piece(pale,p+Vector3.UP*5.34,Vector3(.729,.464,.75),yaw)
   if k==11:continue
   var high=p+axis*.76+Vector3.UP*5.688
   beam(pale,p+Vector3.UP*4.04,high,.22)
   beam(pale,p+axis*1.55+Vector3.UP*4.04,high,.22)
  piece(pale,start+Vector3.UP*5.92,Vector3(17.74,.651,1.813),yaw)
  piece(tar,start+Vector3.UP*6.314,Vector3(17.98,.126,1.904),yaw)

func masonry(a,b,material,width,height):
 var dir=b-a
 var yaw=atan2(dir.x,dir.z)
 piece(material,a.lerp(b,.5),Vector3(width,height,dir.length()+.027),yaw)

func headrace(side):
 var water=preload("res://cataracts.gd")
 for i in 9:
  var d=6.783*i/9.
  var depth=6.783*(i+1)/9.
  var here=water.course(side,d,.0)
  var ahead=water.course(side,depth,.0)
  var breadth=water.course(side,d,-1.).distance_to(water.course(side,d,1.))
  masonry(here-Vector3.UP*4.44,ahead-Vector3.UP*4.44,ashlar,breadth+.411,8.518)
  masonry(here-Vector3.UP*.252,ahead-Vector3.UP*.252,roofs[1],breadth+.191,.212)
  for s in [-1.,1.]:
   var a=water.course(side,d,s*1.014)
   var b=water.course(side,depth,s*1.014)
   masonry(a-Vector3.UP*1.56,b-Vector3.UP*1.56,ashlar,.533,3.76)
   masonry(a+Vector3.UP*.302,b+Vector3.UP*.302,pale,.683,.118)
   masonry(a+Vector3.UP*.409,b+Vector3.UP*.409,bronze,.497,.083)
   # The first upstream newel on the eastern race would emerge
   # through the deck. That curb ends under the bridge instead.
   if i in [0,4,8] and !(i==0 and side>.0 and s<.0):
    var h=.537 if i==0 else .274
    var p=a+Vector3.UP*h
    piece(ashlar,p-Vector3.UP*1.236,Vector3(.871,2.948,.767),-.816*side,.0,"turned")
    piece(pale,p+Vector3.UP*.246,Vector3(.969,.173,.966),-.816*side,.0,"turned")
    piece(roofs[1],p+Vector3.UP*.598,Vector3(.839,.597,.844),-.816*side,.0,"cap8")
    piece(gold,p+Vector3.UP*.994,Vector3(.096,.464,.093),.0,.0,"rod")

func cascade():
 # The cataracts have a stone lip, a headrace, and a cypress-lined approach.
 for signum in [-1.,1.]:
  headrace(signum)
  var base=Vector3(11.64*signum,-3.86,-37.44)
  for j in 4:
   var p=base+Vector3(signum*(2.34+j*1.087),0,1.17*j)
   piece(shadow,p-Vector3.UP*5.16,Vector3(1.47,10.721,1.92),.69*signum)
   piece(pale,p+Vector3.UP*.568,Vector3(1.683,.284,2.047),.69*signum)
   piece(roofs[1],p+Vector3.UP*1.136,Vector3(1.578,.66,1.65),0.,0.,"cap8")
   piece(gold,p+Vector3.UP*1.78,Vector3(.061,1.69,.061))
   piece(windows,p+Vector3.UP*2.606,Vector3(.186,.367,.186))
  for n in 43:
   var z=-rng.randf_range(26.8,54.)
   var x=signum*(rng.randf_range(11.71,13.618)+(-z-26.8)*.311)
   var y=-9.32+(-z-26.8)*.378+rng.randf_range(-1.14,1.05)
   var peak=Vector3(x,y,z)
   var h=rng.randf_range(2.86,6.1)
   piece(tar,peak-Vector3.UP*1.91,Vector3(.167,4.66,.162))
   for i in 6:
    var leaf=peak+Vector3.UP*h*(i*.132-.166)
    var radius=(.219-.024*i)*h
    piece(roofs[1],leaf,Vector3(radius,h*.615,radius),rng.randf_range(0,TAU),.03,"cap8")

func lower_river():
 var river=MeshInstance3D.new()
 river.mesh=PlaneMesh.new()
 river.mesh.size=Vector2(95.,116.)
 river.position=Vector3(0,-24.369,-39.21)
 river.material_override=ShaderMaterial.new()
 river.material_override.shader=preload("res://river.gdshader")
 room.air.river=river.material_override
 river.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 room.add_child(river)
 # Form the shoulders dropping away under the house so there is rock rather
 # than sky when the viewer looks down from the balustrade.
 var plants=preload("res://dressing.gd").new()
 plants.room=room
 preload("res://gorge.gd").new().carve(room,plants,rng)
 for signum in [-1.,1.]:
  var wall=Vector3(signum*5.187,0,-6.277)
  piece(ashlar,wall-Vector3.UP*12.21,Vector3(3.79,24.16,3.434))
  for j in 6:
   var foot=wall+Vector3(-signum*.62,-j*3.44,-1.83)
   piece(pale,foot-Vector3.UP*.327,Vector3(1.927,.356,1.691))
   piece(ashlar,foot-Vector3.UP*1.97,Vector3(1.378,3.272,1.261))
