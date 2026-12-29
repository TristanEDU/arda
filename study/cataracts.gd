extends RefCounted
# Pair the spill from the stone races with the pool below. Give each stream
# its own speed at the lip. UV.y measures time in free fall, in seconds.
const RIVER=-24.369
const GRAVITY=9.81
var rng=RandomNumberGenerator.new()
var sheet=SurfaceTool.new()
var spray=SurfaceTool.new()
var vertex=0
var cards=0

func tint(st,p,uv,phase,kind):
 st.set_uv(uv)
 st.set_uv2(Vector2(phase,kind))
 st.set_normal(Vector3.BACK)
 st.add_vertex(p)

func join(st,i,dx):
 for j in [i,i+dx,i+1,i+1,i+dx,i+dx+1]:st.add_index(j)

# The bridge follows an older path. Each millrace turns on the last
# approach. Follow the same curve with water, bed, curbs and cut stones.
static func course(side,d,across):
 var nose=Vector3(-9.302,-3.658,-37.112) if side<0. else Vector3(9.63,-3.663,-36.695)
 var heading=.785 if side<0. else -.878
 var normal=Vector3.BACK.rotated(Vector3.UP,heading)
 var tangent=Vector3.RIGHT.rotated(Vector3.UP,heading)
 var bend=smoothstep(.214,6.42,d)
 var height=.079*d+.043*sin(d*3.16)
 var span=lerpf(2.456 if side<0. else 1.727,1.633,bend)+.066*sin(1.726*d)
 return nose-normal*d+tangent*(span*across-.627*side*bend)+Vector3.UP*height

func race(side):
 var cells=26
 var cols=12
 var seed_value=36.41 if side<0. else 18.21
 for i in cells+1:
  for k in cols+1:
   var u=k/float(cols)
   var d=6.783*i/cells
   var p=course(side,d,(u-.5)*2.001)
   var transit=-(d+.101)/2.316
   p.y-=.036*sin((d+.4)*2.47+u*5.831)*smoothstep(.13,3.67,d)
   tint(sheet,p,Vector2(u,transit),seed_value,3.)
   if i*k>0:join(sheet,vertex-cols-2,cols+1)
   vertex+=1

func runnel(origin,normal,side,width,speed,index,seed_value):
 var steps=42 if index==0 else 27
 var cols=24 if index==0 else 4
 var lifetime=sqrt((origin.y-RIVER+1.05)*2./GRAVITY)
 var drift=rng.randf_range(-.198,.198)
 var roughness=rng.randf_range(.083,.293)
 for j in steps+1:
  var u=float(j)/steps
  var seconds=lifetime*u
  var drop=GRAVITY*.5*seconds*seconds
  var mid=origin+Vector3.DOWN*drop+normal*speed*seconds
  mid+=side*(drift*seconds+.21*sin(u*4.47+seed_value)*u*u)
  for i in cols+1:
   var edge=float(i)/cols
   var jet=sin(seed_value+edge*21.3)+.46*sin(seed_value*3.33+edge*36.3)
   var x=(edge-.5)*width*(1.-.16*sin(PI*u)+u*u*.572)
   var arc=(jet*roughness+.121*cos(edge*5.4))*seconds
   var p=mid+side*(x+.126*jet*u)+normal*arc
   tint(sheet,p,Vector2(edge,seconds),seed_value,0. if index==0 else 1.)
   if j>0 and i>0:join(sheet,vertex-cols-2,cols+1)
   vertex+=1

func spindrift(p,radius,phase,drift):
 # Swirls in rising spray overlap in depth. Pitch toward the gallery so that
 # the particle never turns edge-on when looking over the coping.
 var front=(Vector3(0,1.6,-5.)-p).normalized()
 var side=Vector3.UP.cross(front).normalized()
 var up=front.cross(side)
 for q in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,1)]:
  var world=p+(side*(q.x-.5)+up*(.5-q.y))*radius
  tint(spray,world,q,phase,drift)
 join(spray,cards,2)
 cards+=4

func pour(origin,width,heading,speed,count):
 var normal=Vector3.BACK.rotated(Vector3.UP,heading)
 var side=Vector3.RIGHT.rotated(Vector3.UP,heading)
 var phase=rng.randf_range(.5,81.)
 runnel(origin,normal,side,width,speed,0,phase)
 for jet in count:
  var rel=(float(jet)+rng.randf_range(.19,.81))/count
  var start=origin+side*width*(rel-.5)+normal*rng.randf_range(-.182,.121)
  start.y+=rng.randf_range(-.081,.056)
  var across=width/count*rng.randf_range(1.34,3.07)
  var flow=speed*rng.randf_range(.829,1.367)
  runnel(start,normal,side,across,flow,1+jet,phase+2.87*jet)
 var pool=origin+normal*speed*sqrt(2.*(origin.y-RIVER)/GRAVITY)
 pool.y=RIVER
 for j in (11 if count>=8 else 4):
  var top=pow(rng.randf(),2.)*6.09
  var p=pool+Vector3.UP*(.37+top)
  p+=side*rng.randf_range(-1.7,1.7)+normal*rng.randf_range(-.3,2.09)
  spindrift(p,rng.randf_range(3.6,6.22)+.23*top,phase+float(j)*2.2,2.)

func batch(room,brush,priority):
 var body=MeshInstance3D.new()
 body.mesh=brush.commit()
 body.material_override=room.water
 body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 body.extra_cull_margin=1.2
 body.sorting_offset=priority
 room.add_child(body)

func build(room):
 rng.seed=14642
 sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
 spray.begin(Mesh.PRIMITIVE_TRIANGLES)
 race(-1.)
 race(1.)
 pour(Vector3(-9.88,-3.658,-36.5),3.49,.765,2.253,12)
 pour(Vector3(-8.36,-3.667,-37.86),1.35,.865,1.978,5)
 pour(Vector3(9.63,-3.663,-36.695),2.7,-.878,2.418,9)
 pour(Vector3(18.8,1.1,-58.),2.81,-.4,1.938,5)
 pour(Vector3(-18.6,1.8,-59.2),3.2,.46,1.821,6)
 # Where the high river breaks at the upper sill.
 pour(Vector3(-8.51,16.274,-95.931),1.724,.228,1.552,7)
 pour(Vector3(-6.83,16.232,-95.871),1.353,.305,1.761,6)
 pour(Vector3(-5.699,16.241,-95.852),.382,.517,1.478,3)
 pour(Vector3(1.258,11.413,-96.237),1.402,-.714,1.382,5)
 batch(room,sheet,0.)
 batch(room,spray,-.9)
