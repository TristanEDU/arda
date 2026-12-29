extends RefCounted

var room
var stone
var vein
var bronze
var slate
var moss
var towers
var coping=preload("res://coping.gd").new()

func fit(r):
 room=r
 seed(488)
 coping.begin(r)
 stone=r.mat("d1c5ac","medieval_blocks_03")
 vein=r.mat("a09886","medieval_blocks_03")
 bronze=r.mat("987544","",.006,.63)
 slate=r.mat("31545a","medieval_blocks_03")
 moss=r.mat("4d6352","medieval_blocks_03")
 # A loggia rather than a mural. Keep the central bay clear for people.
 r.put(stone,Vector3(0,-.28,-6.98),Vector3(8.42,.52,3.22))
 preload("res://paving.gd").new().lay(r)
 for x in [-3.93,-1.31,1.31,3.93]:r.block(x,-5.33,.38,.44)
 for side in [-1,1]:
  var x=side*2.62
  r.block(x,-5.49,2.37,.59)
  rail(Vector3(side*3.992,0,-6.892),Vector3.FORWARD,3.044,4)
  for z in [-6.12,-8.314]:
   var p=Vector3(side*3.99,0,z)
   r.put(vein,p+Vector3.UP*.56,Vector3(.348,1.12,.348))
   r.put(stone,p+Vector3.UP*1.132,Vector3(.445,.11,.445))
   r.put(bronze,p+Vector3.UP*1.254,Vector3(.204,.211,.204),"orb")
 rail(Vector3(0,0,-8.34),Vector3.RIGHT,8.,11)
 coping.close()
 preload("res://starwort.gd").new().arrange(r)
 var garden=preload("res://dressing.gd").new()
 garden.room=r
 for side in [-1,1]:
  garden.prop("brass_pot_01",Vector3(side*3.49,.006,-7.872),.58,side*.57)
  garden.prop("fern_02",Vector3(side*3.49,.493,-7.872),.427,side)
  var root=Vector3(side*3.674,.0,-7.056)
  r.put(vein,root+Vector3.UP*.104,Vector3(.357,.201,.357),"rod")
  r.put(stone,root+Vector3.UP*.189,Vector3(.387,.049,.387),"rod")
  r.put(r.dark,root+Vector3.UP*.215,Vector3(.329,.016,.329),"rod")
  garden.prop("fern_02",root+Vector3.UP*.202,.344,side*1.25)
  r.block(root.x,root.z,.356,.356)
  r.block(side*3.49,-7.872,.55,.55)

 ravine(garden)

func leaf_curve(material,p,q,end,diam):
 var prev=p
 for i in range(1,7):
  var a=i/6.
  var v=p.lerp(q,a).lerp(q.lerp(end,a),a)
  room.beam(material,prev,v,diam)
  prev=v

func rail(mid,axis,length,divisions):
 var across=Vector3(absf(axis.x),0,absf(axis.z))
 var thick=Vector3(1.,0,1.)-across
 coping.rail(mid,axis,length)
 for bar in [[.083,.166,.246],[.193,.052,.272],[.88,.069,.204]]:
  room.put(stone if bar[0]!=.88 else vein,mid+Vector3.UP*bar[0],across*length+thick*bar[2]+Vector3.UP*bar[1])
 var w=length/divisions
 for i in divisions:
  var p=mid+axis*((i+.5)*w-length*.5)
  for s in [-1,1]:
   var a=p+axis*(s*w*.48)
   room.put(vein,a+Vector3.UP*.53,across*.056+Vector3.UP*.67+thick*.125)
   leaf_curve(stone,a+Vector3.UP*.242,a+Vector3.UP*.72,p+Vector3.UP*.89,.081)
   leaf_curve(stone,p+Vector3.UP*.19,a+Vector3.UP*.45,p+Vector3.UP*.699,.056)
   leaf_curve(bronze,p+Vector3.UP*.188,p+axis*(s*.089)+Vector3.UP*.49,p+Vector3.UP*.63,.021)
   room.put(bronze,p+axis*s*w*.48+Vector3.UP*.54,Vector3(.089,.125,.089),"orb")

func ravine(garden):
 var r=room
 seed(4123)
 var lights=r.mat("edaf66","",.42)
 r.tower_lights=lights
 var brass=r.mat("d19950","",.18,.49)
 var cones={}
 for i in [6,8,12]:
  var cone=CylinderMesh.new()
  cone.top_radius=.016
  cone.bottom_radius=.5
  cone.height=1
  cone.radial_segments=i
  cone.rings=0
  cones[i]=cone
  r.meshes["cap"+str(i)]=cone
 var grove=preload("res://evergreen.gd").new()
 for side in [-1,1]:
  for j in 5:
   var z=-17-j*13.9
   var x=side*(16.2+j*5+randf_range(-1.5,3.))
   var y=[-4.,-.67,2.5,5.4,9.42][j]+randf_range(-2.,2.)
   garden.prop("mountainside",Vector3(x,y-27,z),28.,side*-.7+randf_range(-.37,.37))
   if j>=1:garden.prop("rock_face_02",Vector3(x+side*7.,y-34,z+1),28.,side*-.88)
   for k in 32:
    var spot=Vector3(x+randf_range(-6.8,6.8),y-6.7,z+randf_range(-7.,6.8))
    grove.tree(spot,randf_range(4.2,9.7))
   if j>0 and (side>0 or j==2):
    tower(Vector3(x+side*.1,y-5.5,z),randf_range(8.,14.),brass,lights)
   if (j==1 and side<0) or (j==3 and side>0):
    tower(Vector3(x+side*4.3,y-8.,z+1.8),randf_range(14.,19.),brass,lights)
  for count in 41:
   grove.tree(Vector3(side*randf_range(8.72,16.3),randf_range(-19.,-16.),randf_range(-24.,-15.)),randf_range(5.,15.3))
  for count in 23:
   var p=Vector3(side*randf_range(10.,14.6),randf_range(-8.5,-6.7),randf_range(-46.,-40.8))
   if side<0:p.z=maxf(p.z,-42.+(p.x+1.2)*.371+2.816)
   grove.tree(p,randf_range(3.,7.3))
  for i in 3:
   garden.prop("fir_sapling",Vector3((7.4+i*2.3)*side,-6.-i*.8,-14-i*3),randf_range(7.1,9.9),.6+2*i)
  garden.prop("mountainside",Vector3(side*18.44,-27,-11.),20.,-side*1.56)
  tower(Vector3(side*18.4,-17.,-42.),16.8 if side==1 else 19.1,brass,lights)
  garden.prop("rock_face_01",Vector3(side*16.36,-24,-41.5),20.6,-side*.43)
  garden.prop("rock_face_01",Vector3(side*27,-18,-59.),21.,-side*.28)
  garden.prop("mountainside",Vector3(side*32,-23,-73.),28.,-side*.83)
 grove.finish(room)
 room.air.breeze=grove.material
 bridge(Vector3(28.1,-.88,-79.),6,8.41,-.3)
 preload("res://headwaters.gd").new().plant(r)
 preload("res://cataracts.gd").new().build(r)
 preload("res://torrents.gd").new().build(r)
 # Atmospheric depth and a soft bed of mist below the cataracts.
 for pair in [[-19,-28,78],[-13,-44,75],[-10,-62,108],[-3,-88,58]]:
  var n=MeshInstance3D.new()
  n.mesh=QuadMesh.new()
  n.mesh.size=Vector2(pair[2],19)
  n.position=Vector3(0,pair[0],pair[1])
  n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  n.material_override=r.clouds
  r.add_child(n)

func tower(p,h,rim,lights):
 var r=room
 var radius=randf_range(.73,1.51)
 var body=Vector3(radius*1.6,h,radius*1.6)
 r.put(vein,p+Vector3.UP*h*.5,body,"rod")
 for offset in [-.48,-.18,.03,2.24,2.46]:
  r.put(stone,p+Vector3.UP*(h+offset),Vector3(2.12*radius,.19,2.12*radius),"rod")
 var top=p+Vector3.UP*h
 var roof=randf_range(1.9,4.39)
 for col in 10:
  var a=TAU*col/10.
  var point=top+Vector3(cos(a),0,sin(a))*.87*radius
  r.put(stone,point+Vector3.UP*1.2,Vector3(.167,2.41,.167),"rod")
  var other=top+Vector3(cos(a+TAU*.1),0,sin(a+TAU*.1))*.87*radius
  r.beam(stone,point+Vector3.UP*1.43,point.lerp(other,.5)+Vector3.UP*2.22,.14)
  r.beam(stone,other+Vector3.UP*1.43,point.lerp(other,.5)+Vector3.UP*2.22,.14)
  for dy in [-.86,-1.91,-2.86]:
   var window=top+(point-top)*.92+Vector3.UP*dy
   r.put(lights if (col+int(dy))%3==0 else slate,window,Vector3(.21,.64,.218),"rod")
  if col%4==0:
   r.put(lights,point+Vector3.UP*1.76,Vector3(.119,.52,.119),"orb")
  if col%2:
   r.put(rim,point+Vector3.UP*2.7,Vector3(.05,1.3,.05),"rod")
 for strip in 5:
  var y=strip/5.
  var dia=radius*2.31*pow(1.-y,1.42)
  r.put(slate,top+Vector3.UP*(2.51+roof*(.16+y*.8)),Vector3(dia,roof*.37,dia),"cap12")
  r.put(rim,top+Vector3.UP*(2.42+roof*.8*y),Vector3(dia,.044,dia),"rod")
 r.put(rim,top+Vector3.UP*1.97,Vector3(1.87*radius,.072,1.87*radius),"rod")
 r.put(rim,top+Vector3.UP*(2.67+roof),Vector3(.1,2.04,.1),"rod")

func bridge(c,n,w,angle):
 var r=room
 var span=Vector3(cos(angle),0,sin(angle))
 var length=n*w
 for bar in [[-.28,.56,2.84],[.21,.39,2.64],[.52,.18,2.82]]:
  r.put(stone,c+Vector3.UP*bar[0],Vector3(length,bar[1],bar[2])).rotation.y=-angle
 for i in n+1:
  var p=c+span*(i*w-length*.5)
  r.put(vein,p-Vector3.UP*13.0,Vector3(.89,26.,2.51)).rotation.y=-angle
  r.put(stone,p-Vector3.UP*3.33,Vector3(1.16,.47,2.71)).rotation.y=-angle
  r.put(stone,p,Vector3(.72,1.72,2.9)).rotation.y=-angle
  if i==n:break
  for segment in 12:
   var a=PI*(segment+.5)/12.
   var mid=p+span*w*(.5-.5*cos(a))+Vector3.UP*(w*.5*(sin(a)-1.)-.64)
   var voussoir=r.put(stone,mid,Vector3(PI*w/24.+.09,.827,2.63))
   voussoir.basis=Basis(Vector3.UP,-angle)*Basis(Vector3.BACK,PI/2.-a)*Basis.from_scale(voussoir.scale)
