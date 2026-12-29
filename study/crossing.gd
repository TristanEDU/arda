extends RefCounted
## The crossing under the high falls. One broad arch passes the full
## river. Smaller openings on its flanks carry the two flood channels.
const FOOT=Vector3(-1.2,-3.5,-42.)
const ROT=-.355
const POST=[-23.17,-17.21,-12.14,-6.016,6.787,12.665,17.979,23.17]
const UP=Vector3.UP
const CROSS=Vector3.RIGHT
const OUT=Vector3.BACK
const CORE=1.163
const BODY=0
const RIM=1
const LIME=2
const BRONZE=3
const STAIN=4
const TILE=5
const ROOT=-21.243
var wall
var r
var rng=RandomNumberGenerator.new()
var turn=Basis(UP,ROT)
var pos=PackedVector3Array()
var normals=PackedVector3Array()
var dyes=PackedColorArray()
var faces=PackedInt32Array()

func site(p):return FOOT+turn*p

func level(x):
 return .64-.00163*x*x

func quad(a,b,c,d,kind,tint=1.):
 var n=(b-a).cross(d-a)
 if n.length_squared()<.0000001:n=(c-b).cross(a-b)
 if n.length_squared()<.0000001:return
 n=n.normalized()
 var i=pos.size()
 var shade=Color(minf(.999,tint),kind*.1,.0)
 for p in [a,b,c,d]:
  pos.append(p)
  normals.append(n)
  dyes.append(shade)
 faces.append(i)
 faces.append(i+2)
 faces.append(i+1)
 faces.append(i)
 faces.append(i+3)
 faces.append(i+2)

func slab(a,b,c,d,lo,hi,kind,tint=1.,caps=false):
 var p=lo*OUT
 var q=hi*OUT
 quad(a+q,b+q,c+q,d+q,kind,tint)
 quad(d+p,c+p,b+p,a+p,kind,tint)
 quad(a+p,b+p,b+q,a+q,kind,tint*.771)
 quad(d+q,c+q,c+p,d+p,kind,tint)
 if caps:
  quad(a+q,d+q,d+p,a+p,kind,tint)
  quad(b+p,c+p,c+q,b+q,kind,tint)

func band(a,b,z,h0,h1,width,kind,tint):
 var start=Vector3(a,level(a),.0)
 var end=Vector3(b,level(b),.0)
 slab(start+UP*h0,end+UP*h0,end+UP*h1,start+UP*h1,z-width,z+width,kind,tint)

func splice(a,b,rx,rz,p,q,kind,tint=1.,sides=8):
 for j in sides:
  var u=TAU*j/sides
  var v=TAU*(j+1)/sides
  var s=CROSS*cos(u)
  var t=CROSS*cos(v)
  var m=OUT*sin(u)
  var n=OUT*sin(v)
  quad(a+s*rx+m*rz,a+t*rx+n*rz,b+t*p+n*q,b+s*p+m*q,kind,tint)

func shaft(center,course,sides=10):
 for j in range(1,course.size()):
  var a=course[j-1]
  var b=course[j]
  splice(center+UP*a[0],center+UP*b[0],a[1],a[2],b[1],b[2],a[3],a[4],sides)

func buttress(x,principal):
 var p=Vector3(x,level(x),.0)
 var a=1. if principal else .747
 # Ends of the cutwaters tie into a moulded bridge seat.
 var top=level(x)
 var base=ROOT-top
 var rows=[
 [base,1.799,3.654,STAIN,.652],[-15.63,1.59,3.317,STAIN,.757],
 [-15.16,1.321,2.962,BODY,.77],[-8.88,1.119,2.811,BODY,.74],
 [-8.76,1.208,2.885,RIM,.866],[-8.43,1.22,2.91,BODY,.916],
 [-8.19,1.136,2.678,STAIN,.588],[-7.893,1.32,2.764,LIME,.787],
 [-7.632,1.016,2.287,BODY,.777],[-4.9,.878,2.12,BODY,.831],
 [-4.74,.933,2.253,RIM,.926],[-4.568,.923,2.221,LIME,.798],
 [-4.487,.729,1.927,BODY,.864],[-1.303,.644,1.873,BODY,.919],
 [-1.153,.875,2.03,RIM,.828],[-.868,.897,2.107,LIME,.712],
 [-.217,.843,2.003,RIM,.918],[-.108,.919,2.067,LIME,.982],
 # Keep the full cap under the stone pavement even on the sloping approaches.
 [-.028,.907,2.028,LIME,.681],[-.016,.0,.0,LIME,.72]]
 for f in rows:
  f[1]*=a
  f[2]*=lerpf(a,1.,.589)
 shaft(p,rows,10)
 for s in [-1.,1.]:
  var z=s*(1.744 if principal else 1.442)
  for signum in [-1.,1.]:
   var stem=p+OUT*z*.933+CROSS*signum*.299*a
   shaft(stem,[[-5.932,.173,.187,BODY,.68],[-4.94,.155,.193,LIME,.922],
    [-4.757,.234,.235,RIM,.913],[-4.616,.21,.203,BODY,.83],
    [-1.52,.14,.15,LIME,.784],[-1.27,.209,.212,RIM,.92],
    [-1.065,.262,.276,RIM,.886]],6)
  var edge=p+OUT*z
  shaft(edge,[[-.087,.459*a,.426*a,BODY,.859],[.211,.309*a,.317*a,LIME,.935],
   [.86,.287*a,.286*a,LIME,.831],[.948,.39*a,.39*a,RIM,.915],
   [1.076,.321*a,.322*a,LIME,.92],[1.141,.0,.0,RIM,.93]])
  if principal:lamp(edge)

func lamp(edge):
 shaft(edge,[[1.05,.168,.164,BRONZE,.922],[1.545,.067,.062,BRONZE,.846],
  [1.604,.098,.108,RIM,.951],[1.689,.089,.091,BRONZE,.717],
  [1.816,.243,.238,BRONZE,.945],[1.876,.233,.227,BRONZE,.882]],8)
 cage(edge+UP*1.872,.467,.211)
 shaft(edge,[[2.329,.249,.242,BRONZE,.984],[2.406,.314,.318,BRONZE,.942],
  [2.461,.317,.32,TILE,.995],[2.552,.156,.158,TILE,.967],
  [2.863,.037,.039,BRONZE,.991],[3.059,.001,.001,BRONZE,.997]],8)

func cage(base,h,radius):
 for j in 4:
  var axis=Vector3.RIGHT.rotated(UP,(j+.5)*PI*.5)
  var stem=base+axis*radius
  splice(stem,stem+UP*h,.019,.019,.022,.022,BRONZE,.766,4)
 wall.piece(wall.windows,site(base+UP*h*.5),Vector3(radius*1.82,h*1.18,radius*1.82),ROT,.0,"bead")

func hood(corner,across,signum):
 var start=corner+UP*2.371
 var pt=start
 for j in range(1,8):
  var u=j/7.
  var q=start+across*signum*(.396*u+.981*u*u)+UP*(u*1.263)
  wall.beam(wall.pale,site(pt),site(q),.201)
  if j<6:
   var arch=pt.lerp(q,.5)
   wall.beam(wall.ashlar,site(arch),site(Vector3(arch.x,corner.y+3.748,arch.z)),.121)
  pt=q

# A sheltered place for a ferryman to sit while the west stair is in use.
func watch():
 var c=Vector3(POST[2],level(POST[2]),.0)
 shaft(c,[[-.846,1.818,1.711,BODY,.734],[-.317,2.337,2.483,BODY,.808],
 [-.228,2.501,2.591,RIM,.935],[-.152,2.559,2.696,RIM,.829],
 [-.094,2.639,2.762,LIME,.927],[.034,.0,.0,BODY,.747]],8)
 for x in [-1.,1.]:
  for s in [-1.,1.]:
   var p=c+CROSS*1.376*x+OUT*1.376*s
   shaft(p,[[-.193,.279,.279,BODY,.778],[.207,.279,.279,RIM,.893],
    [.366,.198,.198,LIME,.92],[2.207,.123,.123,LIME,.957],
    [2.342,.227,.227,RIM,.817],[2.428,.208,.208,LIME,.869],
    [3.6,.199,.199,LIME,.798],[3.739,.276,.276,RIM,.783]],8)
   hood(p,CROSS,-x)
   hood(p,OUT,-s)
 # Hammered copper over timber. The eight hip ribs meet at the weather vane.
 var courses=[[3.527,.021],[3.652,2.143],[3.771,2.314],[3.917,2.617],
  [3.974,2.655],[4.053,2.643],[4.098,2.667],[4.271,2.136],
  [4.558,1.706],[4.94,1.311],[5.536,.867],[6.307,.43],[7.018,.142],[7.248,.049]]
 for i in range(1,courses.size()):
  var last=courses[i-1]
  var next=courses[i]
  var tint=.734 if i<4 else .993
  var kind=STAIN if i<4 else (BRONZE if i in [4,6,13] else TILE)
  var low=c+UP*last[0]
  var high=c+UP*next[0]
  splice(low,high,last[1],last[1],next[1],next[1],kind,tint,8)
  if i<=6:continue
  for j in 8:
   var axis=CROSS.rotated(UP,TAU*j/8.)
   wall.beam(wall.gold,site(low+axis*last[1]),site(high+axis*next[1]),.067)
 shaft(c,[[7.197,.071,.071,BRONZE,.913],[7.374,.144,.144,BRONZE,.914],
  [7.537,.038,.038,BRONZE,.964],[8.173,.0,.0,BRONZE,.977]],6)
 var vane=site(c+UP*7.683)
 wall.beam(wall.gold,vane-CROSS*.541,vane+CROSS*.372,.044)
 wall.piece(wall.gold,vane+CROSS*.346,Vector3(.507,.153,.082),.251,.156,"bead")
 # The lit lamp hangs above walking height.
 cage(c+UP*2.416,.869,.281)
 shaft(c,[[2.184,.046,.046,BRONZE,.812],[2.43,.302,.298,BRONZE,.964]])
 shaft(c,[[3.244,.374,.374,BRONZE,.811],[3.534,.096,.096,BRONZE,.893]])

# A bank of ivy has taken on the down-river face. Hang irregular sprays
# from roots behind the parapet and follow the taper of each buttress.
func sprays(x,z,y,length,spread,count):
 for i in count:
  var ox=rng.randf_range(-spread,spread)
  var drop=length*(1.-.39*absf(ox/spread))*rng.randf_range(.29,1.1)
  var foot=Vector3(x+ox,y+rng.randf_range(-.149,.37),z+rng.randf_range(.0,.211))
  var tip=foot
  var lod=maxi(7,ceili(drop/.131))
  var shift=rng.randf_range(-.433,.428)
  var light=rng.randf()
  var phase=rng.randf_range(-PI,PI)
  for j in range(1,lod+1):
   var f=j/float(lod)
   var root=tip
   tip=foot+Vector3(shift*f+.092*sin(phase+f*6.9),-drop*f,.176*sin(f*PI)+.211*f)
   splice(root,tip,.019,.018,.016,.016,STAIN,.746,3)
   for k in 2:
    var p=tip.lerp(root,rng.randf())
    var scale=rng.randf_range(.076,.216)*(1.07-.52*f)
    var angle=rng.randf_range(-.3,1.24)+PI*k
    var axis=Vector3(cos(angle),rng.randf_range(-.89,.2),sin(angle))
    var blade=axis.normalized()*scale
    var side=Vector3(-.37*axis.z,rng.randf_range(.447,.917),.315*axis.x)*scale
    var node=p+blade
    var kind=7 if light>.78 and rng.randf()<.77 else 6
    quad(p,node-side,node+blade*.893-UP*.067,node+side,kind,rng.randf_range(.487,1.))

func gardens():
 sprays(-11.944,1.533,.98,3.42,1.689,24)
 sprays(-7.133,1.535,.894,2.31,.598,11)
 sprays(-6.333,2.062,-.043,4.13,.419,14)
 sprays(-5.94,2.287,-4.373,1.98,.426,6)
 sprays(6.785,2.022,.08,2.948,.458,18)
 sprays(6.021,1.523,.398,1.661,.617,10)
 sprays(7.031,2.314,-4.374,4.463,.621,13)
 sprays(8.37,1.529,.546,1.463,.646,12)
 sprays(10.97,1.55,1.01,3.92,1.214,21)

# A pair of rising curves meet under each keystone. Construct the stone
# ring and its spandrel from the very same points, including at springing.
func archpoint(start,stop,t,y,width):
 var mid=(start+stop)*.5
 var delta=mid-start
 var xx=.031*t+.969*pow(t,2.257)
 var x=start+delta*xx
 var dy=level(mid)-.896-y
 var p=Vector3(x,y+t*dy,.0)
 var dx=delta*(.031+2.187*pow(t,1.257))
 var off=Vector3(-signf(delta)*dy,absf(dx),.0).normalized()*width
 off.x*=1.-pow(t,12.)
 return p+off

func span(left,right,broad):
 var count=19 if broad else 10
 var offset=.771 if broad else .398
 var a=left+offset
 var b=right-offset
 var rise= -7.451 if broad else -4.59
 var steps=.769 if broad else .452
 var middle=.5*(a+b)
 for s in [-1.,1.]:
  var x=a if s<.0 else b
  var x2=b if s<.0 else a
  for j in count:
   var f=j/float(count)
   var t=(j+1.)/count
   var p=archpoint(x,x2,f,rise,.0)
   var q=archpoint(x,x2,t,rise,.0)
   var u=archpoint(x,x2,f,rise,steps)
   var v=archpoint(x,x2,t,rise,steps)
   var da=p+UP*(level(p.x)-p.y-.13)
   var db=q+UP*(level(q.x)-q.y-.13)
   slab(p,q,db,da,-CORE,CORE,BODY,rng.randf_range(.69,.79))
   var tint=rng.randf_range(.722,.965)
   var face=1.27+rng.randf_range(.003,.026)+(.083 if j==count-1 else .0)
   var mag=.078 if j%5==1 else .028
   slab(p.lerp(q,.013),p.lerp(q,.987),v.lerp(u,.013),u.lerp(v,.013),
    -face,face,LIME if j%5==1 else RIM,tint,true)
   var p1=p.lerp(u,.128)
   var q1=q.lerp(v,.128)
   var edge=face+.143*mag+.035
   slab(p,q,q1,p1,-edge,edge,LIME,.787)
   slab(p.lerp(u,.817),q.lerp(v,.817),v,u,-1.374,1.374,LIME,.687)
   if broad:
    var m=p.lerp(u,.366)
    var n=q.lerp(v,.366)
    slab(p.lerp(u,.297),q.lerp(v,.297),n,m,-edge,edge,BRONZE,.912)
    # Engaged rods carry the load through the haunches.
    if j in [1,4,7,10]:
     for side in [-1.,1.]:
      var from=u.lerp(da,.01)+OUT*1.223*side
      var to=da-UP*.112+OUT*1.19*side
      splice(from,to,.088,.123,.106,.144,LIME,.796,6)
   # Stepped spring course across the thickness of the bridge.
  var core=Vector3(x+s*offset,rise,.0)
  var w=offset+.313
  shaft(core,[[-.619,w*.82,1.369,BODY,.619],[-.386,w*.83,1.542,RIM,.887],
   [-.28,w,1.611,LIME,.923],[-.057,w,1.613,LIME,.819],[.024,w*.746,1.301,RIM,.891]])
 # Crown the two centre stones with a carved shield.
 for s in [-1.,1.]:
  var knuckle=Vector3(middle,level(middle),s*1.349)
  shaft(knuckle,[[-1.376,.016,.017,BRONZE,.817],[-.978,.371,.211,RIM,.896],
   [-.471,.392,.191,LIME,.951],[-.39,.327,.181,BRONZE,.893],
   [-.118,.387,.199,RIM,.936],[-.069,.024,.02,LIME,.896]],8)
 band(left,right,.0,-.226,.0,1.478,RIM,.911)
 band(left,right,.0,.003,.069,1.391,BODY,.754)
 var z=1.329
 for side in [-1.,1.]:
  var f=z*side
  band(left,right,f,.03,.197,.161,STAIN,.893)
  band(left,right,f,.182,.263,.189,LIME,.882)
  band(left,right,f,.889,.991,.184,RIM,.827)
  band(left,right,f,.977,1.043,.19,LIME,.947)
  var num=roundi((right-left)/.664)
  for k in num:
   var xx=lerpf(left,right,(k+.5)/num)
   var start=Vector3(xx,level(xx),f)
   shaft(start,[[.237,.143,.112,RIM,.764],[.329,.082,.076,RIM,.927],
    [.703,.061,.063,LIME,.937],[.911,.214,.117,RIM,.912]],5)

func build(builder):
 wall=builder
 r=builder.room
 rng.seed=543687
 for i in POST.size():
  var x=POST[i]
  buttress(x,i==3 or i==4)
  if i:span(POST[i-1],x,i==4)
 watch()
 gardens()
 var data=[]
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX]=pos
 data[Mesh.ARRAY_NORMAL]=normals
 data[Mesh.ARRAY_COLOR]=dyes
 data[Mesh.ARRAY_INDEX]=faces
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 var finish=ShaderMaterial.new()
 finish.shader=preload("res://crossing.gdshader")
 finish.set_shader_parameter("stone",preload("res://medieval_blocks_03.jpg"))
 finish.set_shader_parameter("stains",preload("res://mossy_rock.jpg"))
 finish.set_shader_parameter("lime",preload("res://quarry.png"))
 var bridge=MeshInstance3D.new()
 bridge.mesh=mesh
 bridge.material_override=finish
 r.air.keeper.masonry=finish
 bridge.transform=Transform3D(turn,FOOT)
 bridge.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 r.add_child(bridge)
