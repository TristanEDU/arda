extends RefCounted
# A soft pack at the foot of the application cabinet. Local +z faces the
# walking path. Only the number of visible scrolls ever enters this space.
const FOOT=Vector3(-2.694,.008,3.926)
const YAW=2.698
const TARGET=Vector3(-2.632,.391,3.796)
const BOLT=.257
const BEND=.583
const LENGTH=.733
const START=-.32
var frame=Transform3D(Basis(Vector3.UP,YAW),FOOT)
var r
var thread
var brass
var gilt
var iron
var strap
var edge
var penned
var corn
var seals=[]
var parcels=[]
var stowed=0

func link(m,a,b,d):
 return r.beam(m,frame*a,frame*b,d)

func add(m,p,size,kind="box",turn=Basis.IDENTITY):
 var ob=r.put(m,Vector3.ZERO,Vector3.ONE,kind)
 ob.transform=frame*Transform3D(turn*Basis.from_scale(size),p)
 return ob

func trace(m,line,d,closed=false):
 for i in range(0 if closed else 1,line.size()):
  link(m,line[i-1],line[i],d)

# Characteristic roll of the lip and a slight twist where the strap pulls.
func flap(u,v):
 var a=u*2.-1.
 var lateral=1.-.061*pow(v,4.)-.018*v
 var x=a*.345*lateral-.006*v
 var bottom=.129+.058*a*a+.0034*sin(12.*u)
 var top=.487-.015*a*a-.006*sin(u*4.)
 var z=.176-.037*pow(a,4.)-.023*pow(1.-v,5.)+.0073*sin(5.8*u+v*1.9)
 z+=.0057*sin(9.2*v+u)*sin(13.*u+v*3.)
 z+=.004*sin(6.*PI*u)*v*v
 return Vector3(x,lerpf(top,bottom,v),z)

func power(a,q):
 return signf(a)*pow(absf(a),q)

func body(u,v):
 var a=u*TAU
 var x=power(sin(a),.432)
 var z=power(cos(a),.52)
 var rad=.995-.174*pow(1.-v,8.)-.153*pow(v,11.)
 var fold=sin(6.*a+v*5.)*sin(11.*v-2.*a)
 var wrinkle=sin(a*8.-v*3.73)
 return Vector3(x*(.35*rad+.011*fold-.018*pow(1.-v,3.))-.008*v,
  lerpf(.46,.009,v)+.012*wrinkle*(1.-v)*x,
  z*(.141*rad+.0095*wrinkle+.008*fold)+.013*v*v)

func roll(u,v):
 var a=v*TAU+3.5
 var x=START+u*LENGTH
 var tied=exp(-pow((abs(x)-BOLT)*25.,2.))
 var y=BEND+.011*cos(4.*u)-.011*tied+.008*sin(7.83*u+.32)
 var z=-.023+.009*sin(5.*u+.46)
 var rad=.122+.0045*sin(a*3.+u*6.)+.0055*sin(a*2.+u*2.)+.0023*sin(43.*u+2.*a)
 rad-=.011*tied
 rad+=.004*pow(2.*u-1.,8.)
 return Vector3(x+.006*sin(a*2.+u*7.)*pow(2.*u-1.,4.),y+cos(a)*rad,z+sin(a)*rad)

func patch(fn:Callable,nx:int,ny:int,mat,close_u=false,close_v=false):
 var grid=PackedVector3Array()
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var stride=nx+1
 for j in ny+1:
  for i in nx+1:grid.append(fn.call(float(i)/nx,float(j)/ny))
 for j in ny+1:
  for i in nx+1:
   var k=i+j*stride
   var du=grid[k+(1 if i<nx else (1-nx if close_u else 0))]-grid[k-(1 if i>0 else (1-nx if close_u else 0))]
   var dv=grid[k+stride*(1 if j<ny else (1-ny if close_v else 0))]-grid[k-stride*(1 if j>0 else (1-ny if close_v else 0))]
   var n=dv.cross(du).normalized()
   st.set_uv(Vector2(i/float(nx),j/float(ny)))
   st.set_normal(n)
   st.add_vertex(grid[k])
 for j in ny:
  for i in nx:
   var k=i+j*stride
   for a in [k,k+1,k+stride,k+1,k+stride+1,k+stride]:st.add_index(a)
 var ob=MeshInstance3D.new()
 ob.mesh=st.commit()
 ob.material_override=mat
 ob.transform=frame
 r.add_child(ob)
 return ob


func straps(x):
 var side=signf(x)
 var overlap=.5+.384*side
 var lap=flap(overlap,.787)+Vector3.BACK*.012
 var path=[Vector3(lap.x-.021*side,.081,.153),Vector3(lap.x-.01*side,.118,.162),lap]
 for j in range(1,8):
  var p=flap(overlap,.787-.102*j)
  path.append(p+Vector3.BACK*.012)
 # The strap goes right round the bedroll to the buckles at the back.
 path.append(Vector3(x,.531,.108))
 for j in 27:
  var a=1.824-.157*j
  var q=roll((x-START)/LENGTH,(a-3.5)/TAU)
  path.append(Vector3(x,q.y+.005*cos(a),q.z+.005*sin(a)))
 path.append(Vector3(x,.423,-.129))
 path.append(Vector3(.303*side,.265,-.146))
 var s=SurfaceTool.new()
 s.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in path.size():
  var tangent=path[maxi(j-1,0)].direction_to(path[mini(j+1,path.size()-1)])
  var norm=Vector3.RIGHT.cross(tangent).normalized()
  for hand in [-1,1]:
   s.set_normal(norm)
   s.set_uv(Vector2(0. if hand<0 else 1.,float(j)*.087))
   var v=path[j]+Vector3.RIGHT*.023*hand
   s.add_vertex(v)
   if j>0:link(edge,path[j-1]+Vector3.RIGHT*.023*hand,v,.0046)
   if j>2 and j<10:
    var start=path[j-1]+Vector3.RIGHT*.016*hand+norm*.002
    var t=path[j]-path[j-1]
    for i in 3:link(thread,start+t*(i/3.),start+t*((i+.61)/3.),.0017)
 for j in path.size()-1:
  var k=2*j
  for i in [k,k+2,k+1,k+2,k+3,k+1]:s.add_index(i)
 var belt=MeshInstance3D.new()
 belt.mesh=s.commit()
 belt.material_override=strap
 belt.transform=frame
 r.add_child(belt)
 var b=lap+Vector3(.006*side,.011,.003)
 for j in [-1,1]:
  add(gilt,b+Vector3(.031*j,0,0),Vector3(.008,.059,.008),"rod")
  add(gilt,b+Vector3(0,.027*j,.001),Vector3(.069,.009,.009))
  add(brass,b+Vector3(0,.056*j,-.008),Vector3(.056,.016,.012))
  add(gilt,b+Vector3(0,.057*j,.0),Vector3(.009,.009,.006),"orb")
 link(iron,b+Vector3(0,.023,.003),b+Vector3(-.002,-.033,.012),.006)
 for h in [-1,1,2]:
  add(iron,b+Vector3(.0,.012*h,.002),Vector3(.006,.008,.003),"orb")

func border():
 for i in [0.,.992]:
  var line=PackedVector3Array()
  for j in 17:
   var v=j/16.
   line.append(flap(i,v))
   var a=.027 if i<.1 else .966
   var pt=flap(a,v)+Vector3.BACK*.002
   if j<16:link(thread,pt,flap(a,v+.039)+Vector3.BACK*.002,.002)
  trace(edge,line,.012)
 var piping=PackedVector3Array()
 for j in 51:
  var u=j/50.
  piping.append(flap(u,1.))
  if j<50:
   var a=flap(u,.969)+Vector3.BACK*.002
   var b=flap(u+.012,.969)+Vector3.BACK*.002
   link(thread,a,b,.002)
 trace(edge,piping,.012)
 for v in [.074,.918]:
  var rim=PackedVector3Array()
  for j in 68:rim.append(body(j/68.,v))
  trace(edge,rim,.008,true)

# The fold has thickness where the embossed flap turns under the bedroll.
func fold_over(u,v):
 var edge_point=flap(u,.0)
 var hide=Vector3(edge_point.x*.952-.005,.448,.047)
 var point=hide.lerp(edge_point,v)
 point.y+=.022*sin(v*PI*.829)-.01127*v
 point.z+=.017*sin(v*PI)
 return point

func sling():
 # A worn baldric loops on the paving. Keep the hide above both the
 # stone and the heart of the raised rolled seam at the turn.
 var bends=[Vector3(.369,.349,-.084),Vector3(.415,.317,-.081),
  Vector3(.481,.094,-.089),Vector3(.557,.038,-.118),Vector3(.736,.028,-.112),
  Vector3(.807,.023,-.036),Vector3(.784,.046,.068),Vector3(.638,.035,.131),
  Vector3(.539,.026,.144),Vector3(.481,.048,.128),Vector3(.435,.253,.134),
  Vector3(.382,.353,.092)]
 var curve=Curve3D.new()
 curve.bake_interval=.011
 curve.up_vector_enabled=false
 for i in bends.size():
  var a=bends[maxi(i-1,0)]
  var b=bends[i]
  var c=bends[mini(i+1,bends.size()-1)]
  var t=a.direction_to(c)*.369
  curve.add_point(b,-t*a.distance_to(b),t*b.distance_to(c))
 var seam=PackedVector3Array()
 var other=PackedVector3Array()
 var N=82
 var full=curve.get_baked_length()
 var prev=Vector3.FORWARD
 for j in N+1:
  var u=float(j)/N
  var p=curve.sample_baked(full*u,true)
  var a=curve.sample_baked(maxf(.0,full*u-.011))
  var c=curve.sample_baked(minf(full,full*u+.011))
  var t=a.direction_to(c)
  var side=prev.slide(t).normalized()
  if side.length_squared()<.99:side=t.cross(Vector3.RIGHT).normalized()
  prev=side
  side=side.rotated(t,.36*sin(PI*u)-1.016*sin(4.*PI*u)*sin(PI*u))
  var ds=side*(.021+.0034*sin(u*2.41))
  # The seam has a 2.6 mm radius. Lower the free loop until that
  # piping meets the flags, leaving the stitched ends at the buckle.
  p.y-=.007*(1.-smoothstep(.016,.092,p.y))
  var drop=maxf(.0,-.00244+absf(ds.y)-p.y)
  seam.append(p+ds+Vector3.UP*drop)
  other.append(p-ds+Vector3.UP*drop)
 patch(func(u,v):return seam[roundi(v*N)].lerp(other[roundi(v*N)],u),1,N,strap)
 for line in [seam,other]:
  trace(edge,line,.0052)
 for j in range(1,N):
  var p=seam[j].lerp(other[j],.108)
  var q=seam[j+1].lerp(other[j+1],.108)
  link(thread,p,p.lerp(q,.56),.0015)
 for s in [-1.,1.]:
  var end=bends[0 if s<0 else bends.size()-1]
  var center=end+Vector3(-.013,.009,.003*s)
  add(gilt,center,Vector3(.035,.083,.037),"ring",Basis(Vector3.RIGHT,PI*.5))
  add(edge,center+Vector3(-.032,-.026,-.005*s),Vector3(.065,.126,.078),"orb")
  add(gilt,center+Vector3(.002,-.037,-.012*s),Vector3(.014,.014,.014),"orb")

func blanket():
 var fabric=ShaderMaterial.new()
 fabric.shader=preload("res://twill.gdshader")
 fabric.set_shader_parameter("thread",preload("res://quatrefoil_jacquard_fabric.jpg"))
 fabric.set_shader_parameter("plaid",preload("res://plaid.png"))
 patch(roll,56,36,fabric,false,true)
 for side in [0.,1.]:
  var h=side*2.-1.
  var u=Vector3(START+side*LENGTH,BEND+.011*cos(4.*side)+.008*sin(7.83*side+.32),-.023+.009*sin(5.*side+.46))
  var outer=PackedVector3Array()
  for j in 42:outer.append(roll(side,j/42.))
  trace(corn,outer,.007,true)
  add(r.mat("2a453f","quatrefoil_jacquard_fabric"),u,Vector3(.246,.013,.247),"turned",Basis(Vector3.BACK,PI*.5))
  var spiral=PackedVector3Array()
  for i in 88:
   var a=i*.304
   var d=.016+.00116*i
   spiral.append(u+Vector3(h*(.008+.002*cos(a)),d*sin(a),d*.986*cos(a)))
  trace(edge,spiral,.008)


func papers():
 # A bundle of letters in the side pocket. The occluded ends can never
 # reveal file identities, thumbnails or the full length of a collection.
 var leather=r.mat("f5c693","brown_leather")
 var base=Vector3(-.428,.226,.062)
 add(leather,base,Vector3(.173,.38,.175),"turned")
 for h in [-.132,.125]:
  var loop=base+Vector3(.082,h,-.027)
  add(edge,loop,Vector3(.091,.073,.13),"orb")
  add(gilt,loop+Vector3(.0,.002,.067),Vector3(.013,.013,.013),"orb")
 for ht in [-.097,.098]:
  for i in 19:
   var a=i*.348
   var b=a+.232
   link(thread,base+Vector3(.087*cos(a),ht,.088*sin(a)),base+Vector3(.087*cos(b),ht,.088*sin(b)),.00183)
 add(r.mat("291916","brown_leather"),base+Vector3.UP*.192,Vector3(.158,.008,.156),"turned")
 for s in [-.158,-.123,.134,.179]:
  add(edge,base+Vector3.UP*s,Vector3(.178,.019,.181),"turned")
  add(brass,base+Vector3.UP*(s+.006),Vector3(.181,.003,.183),"turned")
 for j in 3:
  var a=j*TAU/3.
  var t=Vector3(cos(a),0.,sin(a))
  var start=base+Vector3.UP*.143+t*.036
  var up=Vector3(-.184+.065*t.x,1.,.032+.092*t.z)
  var end=start+up*[.341,.411,.303][j]
  var pivot=Node3D.new()
  r.add_child(pivot)
  parcels.append(pivot)
  for part in [[.0,1.,.051,penned],[.99,1.002,.053,penned],[1.002,1.004,.036,edge],
    [1.004,1.006,.028,penned],[1.006,1.008,.013,edge],[.577,.66,.056,seals[j]],[.616,.639,.059,gilt]]:
   var ob=link(part[3],start.lerp(end,part[0]),start.lerp(end,part[1]),part[2])
   ob.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   ob.reparent(pivot)
  pivot.hide()

func count(how_many):
 stowed=clampi(how_many,0,3)
 for i in parcels.size():parcels[i].visible=i<stowed

func fit(room):
 r=room
 thread=r.mat("cc9a68","",.019)
 edge=r.mat("b3856b","brown_leather")
 brass=r.worked("a96536",.774)
 gilt=r.worked("e6b565",.764)
 iron=r.worked("452c22",.713)
 strap=r.mat("efb582","brown_leather").duplicate()
 strap.roughness=.493
 strap.cull_mode=BaseMaterial3D.CULL_DISABLED
 penned=r.mat("e4cc9b","",.027).duplicate()
 penned.albedo_texture=preload("res://vellum.png")
 penned.uv1_triplanar=true
 penned.uv1_world_triplanar=true
 penned.uv1_scale=Vector3.ONE*2.97
 corn=r.mat("c3955e","quatrefoil_jacquard_fabric")
 seals=[r.mat("b14128","brown_leather"),r.mat("18605d","brown_leather"),r.mat("bf882a","brown_leather")]
 var hide=ShaderMaterial.new()
 hide.shader=preload("res://wayfarer.gdshader")
 hide.set_shader_parameter("leather",preload("res://roadleather.png"))
 hide.set_shader_parameter("grain",preload("res://brown_leather_normal.jpg"))
 var tooling=hide.duplicate()
 tooling.set_shader_parameter("carved",true)
 patch(body,64,22,hide,true)
 patch(flap,48,24,tooling)
 patch(fold_over,48,9,hide)
 sling()
 add(edge,Vector3(.0,.033,.0),Vector3(.564,.065,.241))
 add(edge,Vector3(.0,.442,.0),Vector3(.539,.03,.221))
 border()
 blanket()
 for s in [-1,1]:straps(s*BOLT)
 papers()
 r.block(FOOT.x-.04,FOOT.z,.918,.312)
