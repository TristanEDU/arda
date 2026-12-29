extends RefCounted
# One continuous floor model for walking, gliding and restoring a saved pose.
# A straight pair of treads leads to a half-turn around an open newel.
const ORIGIN=Vector2(3.532,3.48)
const EYE=1.68
const CLIMB=3.24
const RISER=.18
const LEAD=.49
const FOOT=ORIGIN.y-LEAD
const SHAFT=.714
const INNER=.84
const OUTER=1.54
const RADIUS=1.237
const TOP_EDGE=3.247
const GROUND_STOP=Rect2(1.534,FOOT,4.1,2.8)
const STUDY=0
const FLIGHT=1
const GALLERY=2
const RAIL=Vector3(ORIGIN.x-RADIUS,EYE,FOOT-.095)
const HEAD=Vector3(ORIGIN.x+RADIUS,EYE+CLIMB,TOP_EDGE-.135)
const LOFT=Vector3(2.978,EYE+CLIMB,1.34)
static func region(p):
 if p.z>=ORIGIN.y:
  if p.x<ORIGIN.x-OUTER-.01:return STUDY
  var radius=Vector2(p.x,p.z).distance_to(ORIGIN)
  if radius>=INNER-.0001 and radius<=OUTER+.0001:return FLIGHT
 elif p.z>=FOOT-.0001 and p.x>=ORIGIN.x-OUTER-.0001 and p.x<=ORIGIN.x-INNER+.0001:
  return FLIGHT
 elif p.y>3.6:return GALLERY
 return STUDY

static func clear_post(p):
 if region(p)==GALLERY and Vector2(p.x,p.z).distance_to(ORIGIN)<SHAFT:
  # Older poses inside the stone newel move only as far as its front edge.
  p.z=ORIGIN.y-sqrt(maxf(0.,SHAFT*SHAFT-pow(p.x-ORIGIN.x,2.)))-.008
 return p

static func gallery(p):
 if p.x<2.872 or p.x>ORIGIN.x+OUTER or p.z<.016:return false
 if p.z>TOP_EDGE and (p.x<ORIGIN.x+INNER or p.z>=ORIGIN.y):return false
 # No tunnelling through the star table from the back of the landing.
 if p.x>4.213 and p.z<1.489:return false
 if Vector2(p.x,p.z).distance_to(ORIGIN)<SHAFT:return false
 return true

static func phase(p):
 if p.z<ORIGIN.y:return clampf((p.z-FOOT)/LEAD*2.,0.,2.)
 var a=atan2(p.z-ORIGIN.y,p.x-ORIGIN.x)
 if a<0.:a+=TAU
 return clampf(18.-a*16./PI,2.,18.)

static func ground(p):
 match region(p):
  FLIGHT:return phase(p)*RISER
  GALLERY:return CLIMB
 return 0.

static func circle(u,radius=RADIUS):
 var a=(18.-u)*PI/16.
 return Vector2(ORIGIN.x+cos(a)*radius,ORIGIN.y+sin(a)*radius)

static func tread(u,radius=RADIUS,eye=EYE):
 if u<=2.:return Vector3(ORIGIN.x-radius,u*RISER+eye,FOOT+u*.5*LEAD)
 var c=circle(u,radius)
 return Vector3(c.x,u*RISER+eye,c.y)

static func radius_for(p):
 if p.z<=ORIGIN.y and p.x<=ORIGIN.x:return ORIGIN.x-p.x
 return Vector2(p.x,p.z).distance_to(ORIGIN)

static func slide(p,q):
 if p.z>=ORIGIN.y and q.z>=ORIGIN.y:
  var planar=Vector2(q.x,q.z)-ORIGIN
  var at=ORIGIN+planar.normalized()*clampf(planar.length(),INNER+.0005,OUTER-.0005)
  q.x=at.x
  q.z=at.y
 elif q.z>=FOOT and q.x<ORIGIN.x:
  q.x=clampf(q.x,ORIGIN.x-OUTER+.0005,ORIGIN.x-INNER-.0005)
 elif q.z>=TOP_EDGE and q.z<ORIGIN.y and q.x>ORIGIN.x:
  q.x=clampf(q.x,ORIGIN.x+INNER+.0005,ORIGIN.x+OUTER-.0005)
 return q

static func deck_route(a,b):
 var route=[a]
 if a.z>TOP_EDGE:route.append(HEAD)
 var last=HEAD if b.z>TOP_EDGE else b
 var source=route.back()
 var near=Geometry2D.get_closest_point_to_segment(ORIGIN,Vector2(source.x,source.z),Vector2(last.x,last.z))
 var crossing=near.distance_to(ORIGIN)<SHAFT+.012
 if crossing:
  route.append(Vector3(source.x,source.y,minf(source.z,2.635)))
 # Either leg of this L stays clear of the planetarium.
 if maxf(source.x,last.x)>4.17 and minf(source.z,last.z)<1.56:
  route.append(Vector3(3.91,CLIMB+EYE,1.781))
 if crossing:
  route.append(Vector3(last.x,last.y,minf(last.z,2.635)))
 if b.z>TOP_EDGE:route.append(HEAD)
 route.append(b)
 return route

static func along(a,b):
 var first=phase(a)
 var last=phase(b)
 var r0=radius_for(a)
 var r1=radius_for(b)
 var count=maxi(1,ceili(absf(first-last)*6.))
 var path=[a]
 for i in range(1,count):
  var u=i/float(count)
  var turn=lerpf(first,last,u)
  var around=lerpf(r0,r1,smoothstep(.0,1.,u))
  var point=tread(turn,clampf(around,INNER+.001,OUTER-.001))
  point.y+=lerpf(a.y-first*RISER-EYE,b.y-last*RISER-EYE,u)
  path.append(point)
 path.append(b)
 return path

static func join(path):
 var curve=Curve3D.new()
 curve.up_vector_enabled=false
 curve.bake_interval=.02
 var previous=Vector3.INF
 for point in path:
  if point.distance_to(previous)>.00003:
   curve.add_point(point)
   previous=point
 if curve.point_count==1:curve.add_point(path.back())
 return curve

static func through(a,b,planner):
 var from=region(a)
 var to=region(b)
 if from==STUDY and to==STUDY:return planner.floor_route(a,b)
 if from==GALLERY and to==GALLERY:return join(deck_route(a,b))
 if from==FLIGHT and to==FLIGHT:return join(along(a,b))
 var rising=from<to
 var low=a if rising else b
 var high=b if rising else a
 var path=[]
 if region(low)==STUDY:
  var part=planner.floor_route(low,RAIL)
  if !part:return null
  for i in part.point_count:path.append(part.get_point_position(i))
  low=tread(0.)
 var on_top=region(high)==GALLERY
 var end=tread(18.) if on_top else high
 path.append_array(along(low,end))
 if on_top:path.append_array(deck_route(HEAD,high))
 if !rising:path.reverse()
 return join(path)
