extends RefCounted
# The open well at the back of the study. The contact surface follows
# the line through the eighteen nosings, even when a walk is interrupted.
const Steps=preload("res://stairs.gd")
const LOW=.575
const HIGH=1.808
const LOFT=Steps.CLIMB
const ORIGIN=Steps.ORIGIN
var r
var stone
var cut
var wood
var dust
var dark
var bronze
var brass
var green
var surface={}
var winding=false
var tread_wear
var rng=RandomNumberGenerator.new()

func build(room):
 r=room
 rng.seed=913
 stone=r.mat("b8a58a","medieval_blocks_03")
 cut=r.mat("90755f","medieval_blocks_03")
 wood=r.mat("9a6849","wood_table_001")
 dark=r.mat("46281c","wood_table_001")
 dust=r.mat("6a5b48","stone_tiles")
 bronze=r.worked("906135",.67)
 brass=r.worked("cf9d59",.51)
 green=r.mat("23615c","brown_leather")
 winding=preload("res://carven.gd").new().build(r,"res://winder.oak")
 if !winding:push_warning("Using the plain stair rail")
 else:
  var panes=ShaderMaterial.new()
  panes.shader=preload("res://horn.gdshader")
  panes.set_shader_parameter("shell",preload("res://brown_leather.jpg"))
  r.air.joinery.append(panes)
  if preload("res://carven.gd").new().build(r,"res://horn.oak",panes):
   r.light(Vector3(2.887,.644,2.621),"ffbc6b",1.626,.342)
  else:push_error("Missing horn panes on the stair")
 tread_wear=ShaderMaterial.new()
 tread_wear.shader=preload("res://tread.gdshader")
 tread_wear.set_shader_parameter("stone",preload("res://freestone.png"))
 tread_wear.set_shader_parameter("flint",preload("res://mossy_rock.jpg"))
 stairs()
 landing()
 columns()
 finish()

func side(mat,a,b,c,d,normal):
 if !surface.has(mat):
  var st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  surface[mat]=st
 var g=surface[mat]
 var order=[a,b,c,a,c,d] if (c-a).cross(b-a).dot(normal)>=.0 else [a,c,b,a,d,c]
 for p in order:
  g.set_normal(normal.normalized())
  g.add_vertex(p)

func finish():
 for mat in surface:
  var st=surface[mat]
  st.index()
  var item=MeshInstance3D.new()
  item.mesh=st.commit()
  item.material_override=mat
  r.add_child(item)

func step_at(t,radius,elev):
 var p=Steps.tread(t,radius,0.)
 p.y=elev
 return p

func edge_at(t):
 if t<=2.:return Vector3.LEFT
 var a=(18.-t)*PI/16.
 return Vector3(cos(a),0,sin(a))

func stair(n):
 var surface_height=n*Steps.RISER+.004
 var along=n-1.
 var direction=edge_at(along)
 var face=direction.cross(Vector3.DOWN)
 var a=step_at(along,LOW,surface_height)
 var b=step_at(along,HIGH,surface_height)
 var riser=Vector3.UP*Steps.RISER
 side(tread_wear,a-riser,b-riser,b,a,-face)
 if !winding:
  side(wood,a-Vector3.UP*.064,b-Vector3.UP*.064,b,a,-face)
  # Worn bullnose and a rubbed wire below the exposed lip.
  var cap=.0145
  r.beam(wood,a-Vector3.UP*cap,b-Vector3.UP*cap,.034)
  r.beam(bronze,a-Vector3.UP*.042,b-Vector3.UP*.042,.008)
 var segments=4 if n>2 else 1
 for i in segments:
  var lo=along+i/float(segments)
  var hi=along+(i+1)/float(segments)
  var p=step_at(lo,LOW,surface_height)
  var q=step_at(lo,HIGH,surface_height)
  var x=step_at(hi,HIGH,surface_height)
  var y=step_at(hi,LOW,surface_height)
  var m=edge_at((lo+hi)*.5)
  var low_off=Vector3.DOWN*(.31-.18*float(i)/segments)
  var high_off=Vector3.DOWN*(.31-.18*float(i+1)/segments)
  side(tread_wear,p,q,x,y,Vector3.UP)
  side(cut,p+low_off,q+low_off,x+high_off,y+high_off,Vector3.DOWN)
  side(stone,q,x,x+high_off,q+low_off,m)
  side(cut,p,y,y+high_off,p+low_off,-m)

func stairs():
 for n in range(1,19):stair(n)
 # A cut-stone first step with flaring ends.
 for s in [-1,1]:
  var radius=HIGH if s==1 else LOW
  var p=step_at(.0,radius,.0)
  r.put(cut,p+Vector3.UP*.082,Vector3(.322,.164,.326),"rod")
  r.put(stone,p+Vector3.UP*.154,Vector3(.346,.052,.339),"rod")
  # Swept stringers and three concentric handrail profiles.
  var edge=radius-s*.018
  for item in [[-.114,.163,cut],[-.102,.079,wood],[.139,.08,dark],[.845,.045,bronze],[.926,.108,dark],[.969,.045,wood]]:
   if winding and item[0]>0.:continue
   var previous=Steps.tread(.0,edge,item[0])
   for k in range(1,73):
    var q=Steps.tread(k*.25,edge,item[0])
    if item[0]<-.001:q.y=maxf(.035,q.y)
    r.beam(item[2],previous.lerp(q,-.054),q.lerp(previous,-.054),item[1])
    previous=q
  if winding:continue
  for j in range(19):
   var point=Steps.tread(j,edge)
   point.y=j*Steps.RISER
   post(point,j==0 or j==18 or j%6==0)
   if j<18 and s==1:
    var cross=Steps.tread(j+.5,edge,.491)
    var previous=Steps.tread(j,edge,.247)
    var next=Steps.tread(j+1.,edge,.247)
    for end in [previous,next]:
     r.beam(wood,end,cross,.026)
     r.beam(dark,cross,end+Vector3.UP*.524,.032)
    r.put(bronze,cross,Vector3.ONE*.056,"orb")

func post(at,big=false):
 var base=at+Vector3.UP*.489
 var width=.125 if big else .058
 r.put(wood if big else dark,base,Vector3(width,.948,width),"rod")
 for ring in [[.175,.123,.063],[.201,.183,.026],[.258,.108,.052],[.315,.068,.061],[.745,.112,.074],[.799,.147,.022],[.854,.105,.081]]:
  var d=ring[1]*(1.24 if big else .622)
  r.put(bronze if ring[2]<.03 else dark,at+Vector3.UP*ring[0],Vector3(d,ring[2],d),"rod")
 if !big:return
 r.put(dark,at+Vector3.UP*.136,Vector3(.191,.301,.192))
 r.put(wood,at+Vector3.UP*.272,Vector3(.209,.052,.207))
 r.put(wood,base+Vector3.UP*.453,Vector3(.207,.126,.208))
 r.put(brass,at+Vector3.UP*1.016,Vector3(.163,.042,.163),"rod")
 r.put(dark,at+Vector3.UP*1.116,Vector3(.164,.183,.164),"orb")
 r.put(brass,at+Vector3.UP*1.216,Vector3(.083,.051,.083),"orb")

func railing(a,b,n,shared=false):
 for j in range(n+1):
  var at=a.lerp(b,float(j)/n)
  if j!=0 or !shared:post(at,j==0 or j==n)
  if j==n:break
  if carved:continue
  var next=a.lerp(b,float(j+1)/n)
  for s in [-1,1]:
   var pos=at.lerp(next,.5)+Vector3.UP*.519
   var end=next if s>0 else at
   r.beam(wood,end+Vector3.UP*.272,pos,.031)
   r.beam(wood,pos,end+Vector3.UP*.745,.031)
  r.put(bronze,at.lerp(next,.5)+Vector3.UP*.519,Vector3.ONE*.056,"orb")
 if carved:return
 for item in [[.144,.085,dark],[.836,.052,bronze],[.914,.128,wood],[.956,.052,dark]]:
  var d=Vector3.UP*item[0]
  r.put(item[2],a.lerp(b,.5)+d,(a-b).abs()+Vector3.ONE*item[1])

var carved=false
func landing():
 # The gallery sits on old timbers let into the east wall.
 carved=preload("res://carven.gd").new().build(r)
 if carved:
  var deck=ShaderMaterial.new()
  deck.shader=preload("res://meridian.gdshader")
  deck.set_shader_parameter("boards",preload("res://herringbone_parquet.jpg"))
  deck.set_shader_parameter("rose",preload("res://meridian.png"))
  deck.set_shader_parameter("pores",preload("res://herringbone_parquet_normal.jpg"))
  deck.set_shader_parameter("scratches",preload("res://brown_leather.jpg"))
  deck.set_shader_parameter("tide",preload("res://mossy_rock.jpg"))
  r.put(deck,Vector3(3.978,LOFT-.044,1.551),Vector3(2.837,.088,3.858))
  # A few millimetres of oak between the last stone and the parquet.
  var lip=Vector3(4.739,LOFT-.011,3.417)
  r.put(dark,lip,Vector3(1.158,.031,.142))
  for dz in [-.052,.0,.052]:
   r.put(bronze,lip+Vector3(.0,.014,dz),Vector3(1.134,.005,.006))
  for dx in [-.518,-.334,.317,.501]:
   r.put(brass,lip+Vector3(dx,.015,.0),Vector3(.022,.009,.021),"orb")
 else:
  push_warning("Using plain gallery beams")
  r.put(r.mat("b69470","herringbone_parquet"),Vector3(3.978,LOFT-.073,1.551),Vector3(2.837,.146,3.858))
  for x in [2.643,3.532,4.326,5.093]:
   r.put(dark,Vector3(x,LOFT-.242,1.56),Vector3(.189,.191,3.817))
  for z in [-.274,1.633,3.296]:
   r.put(wood,Vector3(3.971,LOFT-.25,z),Vector3(2.942,.273,.193))
   r.put(bronze,Vector3(3.969,LOFT-.352,z),Vector3(2.952,.034,.212))
 var first=Vector3(2.659,LOFT,-.236)
 var elbow=Vector3(2.659,LOFT,3.371)
 var last=Vector3(5.304,LOFT,-.236)
 railing(first,elbow,12)
 railing(first,last,9,true)
 railing(elbow,Vector3(3.806,LOFT,3.371),4,true)
 # A continuous return keeps the shaft closed on the inside of the turn.
 var a=Vector3(3.806,LOFT,3.371)
 var b=Steps.tread(18.,LOW+.018,0.)
 for y in [.174,.849,.929]:
  r.beam(wood,a+Vector3.UP*y,b+Vector3.UP*y,.068)
 if !carved:
  r.put(wood,first.lerp(elbow,.5)+Vector3(-.064,-.128,0),Vector3(.131,.206,3.883))
  r.put(bronze,first.lerp(elbow,.5)+Vector3(-.139,-.055,0),Vector3(.031,.029,3.918))

func columns():
 var p=Vector3(ORIGIN.x,0,ORIGIN.y)
 r.put(stone,p+Vector3.UP*2.916,Vector3(.631,5.836,.631),"rod")
 r.put(stone,p+Vector3.UP*6.206,Vector3(.648,1.206,.648),"rod")
 for j in 10:
  var a=j*PI/5.
  var stem=Vector3(cos(a),0,sin(a))
  r.beam(cut,p+stem*.328+Vector3.UP*5.728,p+stem*.471+Vector3.UP*6.362,.13)
  r.put(cut,p+stem*.418+Vector3.UP*6.316,Vector3(.178,.237,.178),"orb")
 for y in [6.334,6.497]:
  r.put(stone,p+Vector3.UP*y,Vector3(1.135,.174,1.135),"rod")
  r.put(bronze,p+Vector3.UP*(y-.084),Vector3(1.172,.045,1.172),"rod")
 for j in 8:
  var a=j*PI/4.
  var off=Vector3(cos(a),0,sin(a))*.314
  r.put(cut,p+off+Vector3.UP*2.914,Vector3(.126,5.836,.126),"rod")
 for y in [.137,.344,.479,2.93,3.116,3.204,4.982,5.118,5.367,5.693,5.741]:
  var size=.851+.109*cos(y*9.)
  r.put(stone,p+Vector3.UP*y,Vector3(size,.123,size),"rod")
  r.put(bronze,p+Vector3.UP*(y+.068),Vector3(.732,.029,.732),"rod")
 r.block(3.071,2.827,.137,.137)
 if !carved:
  for pos in [Vector3(3.071,0,2.827),Vector3(4.697,0.,.188)]:
   r.put(wood,pos+Vector3.UP*1.426,Vector3(.171,2.913,.171))
   for y in [.088,.152,.215,2.722,2.883]:
    r.put(bronze if y==.152 else dark,pos+Vector3.UP*y,Vector3(.246,.072,.248))
   r.beam(wood,pos+Vector3.UP*2.126,pos+Vector3(0,2.93,-.819),.133)
 r.light(Vector3(3.97,4.451,2.315),"ffbf75",3.42,1.57)
 r.light(Vector3(3.253,2.743,4.723),"ffbd77",3.32,1.42)
