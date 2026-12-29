extends RefCounted
# Each piece is hewn along the grain of a small tapered log. The two end
# maps have the same pith and orientation. Split faces share the torn rim.
const CENTRE=Vector3(-3.185,.00266,1.655)
const ANGLE=.16
const TILES=[Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN,Vector2.ONE]
var surface=SurfaceTool.new()
var dice=RandomNumberGenerator.new()

func start():
 dice.seed=5181
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func submit(room):
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://kindling.gdshader")
 mat.set_shader_parameter("timber",preload("res://tinder.png"))
 var piece=MeshInstance3D.new()
 surface.index()
 surface.generate_tangents()
 piece.mesh=surface.commit()
 piece.material_override=mat
 room.add_child(piece)
 piece.position=CENTRE
 piece.rotation.y=ANGLE

func dev(a):
 return dice.randf_range(-a,a)

func vertex(p,n,uv,shade):
 surface.set_normal(n)
 surface.set_color(shade)
 surface.set_uv(uv)
 surface.add_vertex(p)

func facet(a,b,c,u,v,w,normal,shade,ends=false):
 var side=(b-a).cross(c-a)
 if side.length_squared()<1e-17:return
 var reversed=side.dot(normal)>0.
 var n=side.normalized()*(-1. if !reversed else 1.)
 var rim=shade
 if ends:rim.a=1.
 vertex(a,n,u,shade)
 if reversed:
  vertex(c,n,w,rim)
  vertex(b,n,v,rim)
 else:
  vertex(b,n,v,rim)
  vertex(c,n,w,rim)

func panel(a,b,c,d,u,v,w,k,normal,shade):
 facet(a,b,c,u,v,w,normal,shade)
 facet(a,c,d,u,w,k,normal,shade)

func tile(t,uv):
 return (TILES[t]+Vector2(.035,.035)+uv*.93)*.5

func billet(origin,axis,radius,kind,start_angle,sweep,exposure=1.,edges=16,rings=6):
 var dir=axis.normalized()
 var across=dir.cross(Vector3.UP).normalized()
 var up=across.cross(dir)
 var whole=sweep>=TAU-.0001
 var angles=[]
 var bark=[]
 var cuts=[]
 var start_crop=Vector2(dice.randf()*.28,dice.randf()*.14)
 var grain_angle=dev(PI)
 var scale_uv=dice.randf_range(.332,.433)
 var tilt=Vector2(dev(.078),dev(.099))
 var warmth=dev(.12)
 var shade=Color(.903,.846+warmth,.791+warmth,0.)*exposure
 var curve=across*dev(radius*.112)+up*dev(radius*.074)
 for i in edges+1:
  var theta=start_angle+sweep*float(i)/edges
  var n=across*cos(theta)+up*sin(theta)
  var scale_r=1.+dev(.061)
  var length_noise=minf(.0071,radius*.142)
  var taper=dev(.052)
  var bevel=Vector2(tilt.x*cos(theta),tilt.y*sin(theta))*radius
  angles.append(n)
  bark.append([scale_r,taper,dev(length_noise)+bevel.x,dev(length_noise)+bevel.y])
  cuts.append(tile(3,Vector2(.5,.5)+Vector2.from_angle(theta+grain_angle)*scale_uv*scale_r))
 if whole:
  bark[edges]=bark[0]
  cuts[edges]=cuts[0]
 var previous=[]
 var last_centre=origin-axis
 var pith=tile(3,Vector2(.5,.5))
 var grain_width=clampf(radius*3.75,.08,.63)
 for j in rings+1:
  var t=float(j)/rings
  var s=t*2.-1.
  var centre=origin+axis*s+curve*sin(PI*t)
  var row=[]
  for i in edges+1:
   var seam=bark[i]
   var fray=seam[2] if j==0 else (seam[3] if j==rings else 0.)
   var p=centre+angles[i]*radius*(seam[0]+seam[1]*s+dev(.016))+dir*fray
   if whole and i==edges:p=row[0]
   row.append(p)
  for i in edges:
   if j==0 or j==rings:
    facet(centre,row[i],row[i+1],pith,cuts[i],cuts[i+1],dir*s,shade,true)
   if j==0:continue
   var q=start_crop+Vector2(.689*i/edges,.836*t)
   var dx=Vector2(.689/edges,0)
   var dy=Vector2(0,.836/rings)
   panel(previous[i],previous[i+1],row[i+1],row[i],tile(kind,q-dy),tile(kind,q+dx-dy),
    tile(kind,q+dx),tile(kind,q),angles[i]+angles[i+1],shade)
  if !whole and j:
   for k in [0,edges]:
    var splay=angles[k].cross(dir)*(-1. if k==0 else 1.)
    var v=start_crop+Vector2(grain_width if k==0 else .0,.839*t)
    var u=Vector2(-grain_width if k==0 else grain_width,.0)
    var dy=Vector2(0,.839/rings)
    panel(last_centre,previous[k],row[k],centre,tile(2,v-dy),tile(2,v+u-dy),tile(2,v+u),tile(2,v),splay,shade)
  last_centre=centre
  previous=row

func stack(room):
 start()
 # The nine variable lengths and offsets use the same eighteen draws as
 # the old heap so that papers, plants and shelves keep their placement.
 for i in 9:
  var length=randf_range(.293,.366)
  var offset=randf_range(-.035,.035)
  var axis=Vector3(length,dev(.015),dev(.023))
  if i<5:
   var p=Vector3(offset,.103,(i-2)*.122)
   billet(p,axis,.064,1 if i%3==0 else 0,dev(.8),TAU,.49,11,3)
  else:
   var p=Vector3(offset,.222,(i-6.5)*.15)
   billet(p,axis,.085,1 if i==7 else 0,dev(.83),TAU,.72,13,4)
 billet(Vector3(-.006,.291,-.222),Vector3(.36,-.019,.024),.094,0,-.18,2.94,.88)
 billet(Vector3(.014,.351,-.084),Vector3(.371,-.011,.024),.094,1,3.22,2.81,1.)
 billet(Vector3(.042,.287,.092),Vector3(.363,.021,-.014),.091,0,.31,2.87,.85)
 billet(Vector3(-.033,.333,.232),Vector3(.353,.012,-.018),.073,0,-.79,2.36,.97)
 billet(Vector3(.023,.443,.027),Vector3(.391,-.005,-.07),.112,0,2.79,2.65,.96,21)
 billet(Vector3(.025,.427,-.172),Vector3(.34,.027,.016),.097,0,4.12,2.31,.92,19)
 billet(Vector3(.061,.411,.178),Vector3(.332,.034,-.084),.076,1,.16,2.989,1.,15)
 # Kindling is tied across the split timber, within easy reach of the fire.
 var centre=Vector3(.117,.512,.024)
 var x=Vector3(.424,-.085,.904).normalized()
 var side=x.cross(Vector3.UP).normalized()
 var up=side.cross(x)
 for i in 14:
  var radius=.0335 if i<9 else (.015 if i<13 else 0.)
  var angle=TAU*i/(9. if i<9 else 4.)
  var p=centre+(side*cos(angle)+up*sin(angle))*radius+x*dev(.025)
  var length=.203+dev(.049)
  var rad=dice.randf_range(.009,.014)
  billet(p,x*length+up*dev(.006)+side*dev(.005),rad,2 if i%3 else 0,dev(PI),TAU,.91,6,3)
 var flax=room.mat("9c7749","quatrefoil_jacquard_fabric")
 for t in [-.087,.087]:
  var a=centre+x*(t-.005)+side*.049
  for i in range(1,43):
   var angle=i*TAU/21.
   var b=centre+x*(t-.005+i*.000247)+(side*cos(angle)+up*sin(angle))*(.0481+.0011*sin(angle*4.))
   room.beam(flax,CENTRE+a.rotated(Vector3.UP,ANGLE),CENTRE+b.rotated(Vector3.UP,ANGLE),.0057)
   a=b
 # A short split and curled slivers where the hatchet snagged.
 for i in 7:
  var axis=Vector3(.041+dev(.024),.006+dev(.007),-.012+dev(.011))
  var p=Vector3(.201+dev(.144),.439+dev(.008),.01+dev(.045))
  billet(p,axis,dice.randf_range(.002,.006),2,dev(.75),2.81,.88,4,2)
 submit(room)

func debris(room):
 start()
 for i in 11:
  var spread=randf_range(.025,.25)
  var place=randf_range(-.332,.34)
  var angle=randf_range(-1.34,1.34)
  for k in 3:
   var p=Vector3(-2.703+spread*.51+dev(.047),.004,1.683+place+dev(.047))
   # Small flat-sided chips sit on the flagstones and avoid the carpet.
   if p.x> -2.651:p.x=-2.651-dev(.005)
   var centre=(p-CENTRE).rotated(Vector3.UP,-ANGLE)
   var axis=Vector3(dice.randf_range(.009,.047),.0001,0.).rotated(Vector3.UP,angle+dev(.4))
   billet(centre,axis,dice.randf_range(.002,.007),2 if k else 0,0.,PI,.88,4,2)
 submit(room)
