extends RefCounted

# Use the same walkable floor as keyboard movement. The grid only proposes
# corners. The actual camera travels on a rounded, clearance-checked curve.
const Steps=preload("res://stairs.gd")
const STEP=.09
const FLOOR=Rect2i(-48,-90,97,146)
const ENTRANCE=[Vector3(0,1.68,4.2),0.,-.069]
const LOOKS=[
 [Vector3(0,1.63,1.19),0.,-.24],
 [Vector3(-2.358,1.58,.59),1.245,-.145],
 [Vector3(2.32,1.61,-1.154),-1.531,.009],
 [Vector3(0,1.72,-7.17),0.,-.09],
 ENTRANCE,
 [Vector3(-.381,1.603,.798),PI-.131,.048],
 [Vector3(.0,1.68,-3.668),.0,.013],
 [Vector3(2.77,1.703,-2.676),0.,-.482],
 [Vector3(-2.452,1.573,-2.639),.246,-.202],
 [Steps.LOFT,.714,-.482],
 [Vector3(3.512,4.91,.515),-1.63,-.253],
 [Vector3(2.635,1.67,1.236),-1.571,.072]
]

# Keep both jambs inside narrow views. Walk back along the open strip.
# The standard panel and every other destination keep their original poses.
func landmark(index,viewport):
 var base=LOOKS[index]
 if index!=6:return base
 var ratio=viewport.x/maxf(1.,viewport.y)
 var z=clampf(-5.134+2.137/maxf(.8,ratio),base[0].z,-2.69)
 return [Vector3(.0,base[0].y,z),base[1],base[2]]

var grid=AStarGrid2D.new()
var obstacles=[]
var clearance=[]
var adjusting=false
# A chosen viewpoint is allowed its own height. After real motion, ease
# all the way to the new floor or the head will stop part-way up.
func settle(p,dt,walking,crouch):
 if !adjusting and !walking and !crouch:return p
 var goal=Steps.ground(p)+Steps.EYE-(.51 if crouch else .0)
 var next=lerpf(p.y,goal,1.-exp(-12.*dt))
 adjusting=crouch or absf(goal-next)>.0013
 p.y=goal if absf(goal-next)<=.0013 else next
 return p

func prepare(barriers):
 obstacles=barriers.duplicate()
 obstacles.append(Steps.GROUND_STOP)
 obstacles.append(Rect2(3.63,-8.1,1.,2.89))
 obstacles.append(Rect2(-4.63,-8.1,1.,2.89))
 for obstacle in obstacles:clearance.append(obstacle.grow(.043))
 grid.region=FLOOR
 grid.cell_size=Vector2(STEP,STEP)
 grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 grid.update()
 for i in range(FLOOR.position.x,FLOOR.end.x):
  for j in range(FLOOR.position.y,FLOOR.end.y):
   var key=Vector2i(i,j)
   if !inside(Vector3(i*STEP,0,j*STEP),clearance):grid.set_point_solid(key)

func clear(p):
 match Steps.region(p):
  Steps.FLIGHT:return absf(p.y-Steps.ground(p)-Steps.EYE)<.96
  Steps.GALLERY:return Steps.gallery(p) and absf(p.y-Steps.CLIMB-Steps.EYE)<.96
 return p.y<2.52 and inside(p,obstacles)

# A saved standing spot can predate the furniture. Preserve height and
# heading, and stay on this floor. Do not snap a valid save to the grid.
func restore(point):
 var p=Steps.clear_post(point)
 if clear(p) or Steps.region(p)!=Steps.STUDY:return p
 if absf(p.x)>4.18 or p.z>4.74 or p.z< -7.94 or p.y<.86 or p.y>2.52:return p
 var cell=Vector2i(roundi(p.x/STEP),roundi(p.z/STEP))
 var best=p
 var distance=1.26*1.26
 for dx in range(-14,15):
  for dz in range(-14,15):
   var q=cell+Vector2i(dx,dz)
   if !FLOOR.has_point(q) or grid.is_point_solid(q):continue
   var test=Vector3(q.x*STEP,p.y,q.y*STEP)
   var d=test.distance_squared_to(p)
   if d>=distance or !clear(test) or !line(test,test):continue
   if !line(test,ENTRANCE[0]) and grid.get_id_path(q,nearest(ENTRANCE[0])).is_empty():continue
   best=test
   distance=d
 return best

func shelf_saves():
 var fixed=0
 var nudged=0
 var worst=.0
 var failed=0
 # Only sample where the old ladder, stool and nearby map allowed a save.
 var old=Rect2(3.14,-2.415,1.74,1.35)
 for i in 26:
  for j in 19:
   var p=Vector3(2.506+i*.066,1.17+.17*((i+j)%4),-2.94+j*.075)
   if old.has_point(Vector2(p.x,p.z)):continue
   var next=restore(p)
   if clear(p):
    fixed+=1
    if next!=p:failed+=1
   else:
    nudged+=1
    worst=maxf(worst,next.distance_to(p))
   if !clear(next) or p.y!=next.y or next.distance_to(p)>.98 or !route(next,LOOKS[2][0]) or !route(next,LOOKS[7][0]):
    if failed<5:print("Trapped at the stacks ",p," to ",next)
    failed+=1
 print("Library saves ",fixed," exact, ",nudged," adjusted by up to ",worst,", failures ",failed)
 return failed==0 and fixed>0 and nudged>0

func door_saves():
 var failures=0
 var changed=0
 var fixed=0
 var furthest=.0
 # Sample the old passable strip in front of the cabinet at different
 # heights. A new bag, staff or lantern must leave a way to the door.
 for i in 31:
  for j in 15:
   var p=Vector3(-4.169+.108*i,1.17+.17*((i+j)%4),3.191+.109*j)
   if (p.x< -2.23 and p.x>= -3.87 and p.z<3.64) or (p.x< -1.785 and p.x>= -3.935 and p.z>3.994):continue
   var next=restore(p)
   if clear(p):
    fixed+=1
    if p!=next or !route(next,ENTRANCE[0]):
     if failures<6:print("No way out at ",p)
     failures+=1
    continue
   changed+=1
   furthest=maxf(furthest,p.distance_to(next))
   if !clear(next) or next.y!=p.y or next.distance_to(p)>1.16 or !route(next,ENTRANCE[0]):
    if failures<6:print("Obstructed old position ",p," restored to ",next)
    failures+=1
 print("Old positions by the doors ",fixed," still, ",changed," adjusted by up to ",furthest,", failures ",failures)
 return failures==0 and fixed>0 and changed>0

func walk(p,delta):
 var q=p+delta
 if Steps.region(p)==Steps.FLIGHT:q=Steps.slide(p,q)
 var climb=Steps.ground(q)-Steps.ground(p)
 if absf(climb)>.273:return p
 q.y+=climb
 if clear(q):return q
 return p

func floor_y(p):
 return Steps.ground(p)

func upper_end(a,b):
 return Steps.region(a)!=Steps.STUDY or Steps.region(b)!=Steps.STUDY

func inside(p,boxes):
 if abs(p.x)>4.18 or p.z>4.74 or p.z< -7.94:return false
 if p.z< -5.21 and abs(p.x)>3.63:return false
 var pos=Vector2(p.x,p.z)
 for rect in boxes:
  if rect.has_point(pos):return false
 return true

func line(a,b):
 # Separating-axis test along x, z and the perpendicular to the segment.
 # Extra margin prevents the baked curve cutting through a convex corner.
 var start=Vector2(a.x,a.z)
 var finish=Vector2(b.x,b.z)
 var mid=(start+finish)*.5
 var span=finish-start
 var normal=Vector2(span.y,-span.x)
 for rect in clearance:
  # Rect2 excludes its right and lower edges. The segment test below
  # includes both. Use physical clearance at either endpoint within
  # the last tenth of a millimetre of the extra steering margin.
  var margin=rect.grow(.0001)
  if margin.has_point(start) or margin.has_point(finish):
   rect=rect.grow(-.043)
  var offset=mid-rect.get_center()
  var half=rect.size*.5
  if absf(offset.x)>half.x+absf(span.x)*.5:continue
  if absf(offset.y)>half.y+absf(span.y)*.5:continue
  if absf(offset.dot(normal))>half.dot(normal.abs()):continue
  return false
 return true

func nearest(p):
 var cell=Vector2i(roundi(p.x/STEP),roundi(p.z/STEP))
 for radius in 5:
  for dx in range(-radius,radius+1):
   for dy in range(-radius,radius+1):
    var key=cell+Vector2i(dx,dy)
    if !FLOOR.has_point(key) or grid.is_point_solid(key):continue
    if line(p,Vector3(key.x*STEP,p.y,key.y*STEP)):return key
 return FLOOR.end

# An open survey tray may ask for a miniature of one walk. Use the actual
# floor curve. The preview never moves the camera or borrows the live tween.
func imprint(p):
 return [roundi(p.x*100.),roundi((p.y-Steps.EYE)*100.),roundi(p.z*100.)]

func trace_floor(p,arrival,size):
 if arrival<0 or arrival>=LOOKS.size():return []
 var q=landmark(arrival,size)[0]
 var curve=route(p,q)
 if curve==null:return []
 var length=curve.get_baked_length()
 if length<.035:return []
 var steps=clampi(ceili(length/.162),1,128)
 var dots=[imprint(p)]
 for i in range(1,steps):
  dots.append(imprint(curve.sample_baked(length*float(i)/steps)))
 dots.append(imprint(q))
 return dots

func tray(room,args):
 if room.locked or !room.desktop or args.size()!=3:return
 if !args[1].is_valid_int() or !args[2].is_valid_int():return
 var token=args[1].to_int()
 var stop=args[2].to_int()
 if token<1 or token>2147483647 or stop< -1 or stop>=LOOKS.size():return
 var here=room.cam.position
 var out=[imprint(here),roundi(wrapf(room.yaw,-PI,PI)*1000.),
          trace_floor(here,stop,room.get_viewport().get_visible_rect().size)]
 print("WESTLANDS_FOOTPATH ",token," ",JSON.stringify(out))

func route(a,b):
 return Steps.through(a,b,self)

func floor_route(a,b):
 var path=[a]
 if !line(a,b):
  var begin=nearest(a)
  var end=nearest(b)
  if begin==FLOOR.end or end==FLOOR.end:return null
  var points=grid.get_point_path(begin,end)
  if points.is_empty():return null
  var current=a
  var at=0
  while at<points.size():
   if line(current,b):break
   var found=false
   for i in range(points.size()-1,at-1,-1):
    var pos=Vector3(points[i].x,1.68,points[i].y)
    if line(current,pos):
     current=pos
     path.append(pos)
     at=i+1
     found=true
     break
   if !found:return null
 path.append(b)
 var curve=Curve3D.new()
 curve.up_vector_enabled=false
 curve.bake_interval=.027
 curve.add_point(a)
 for i in range(1,path.size()-1):
  var p=path[i]
  var left=p.move_toward(path[i-1],minf(.43,p.distance_to(path[i-1])*.4))
  var right=p.move_toward(path[i+1],minf(.43,p.distance_to(path[i+1])*.4))
  var fillet=[]
  var prev=left
  for k in range(1,9):
   var f=k*.125
   var step=left.lerp(p,f).lerp(p.lerp(right,f),f)
   if !line(prev,step):
    fillet.clear()
    break
   fillet.append(step)
   prev=step
  if fillet.size():
   curve.add_point(left)
   for point in fillet:curve.add_point(point)
  else:curve.add_point(p)
 curve.add_point(b)
 return curve

# Mix gaze and arc length so a trip around the desk slows while you turn.
# Tangents alone would point across the room as the traveller passes a prop.
# Keep the destination in view when it is a physical object, and retain the
# original forward-facing arrival at open spaces or a very short distance.
func level_view(path,length,initial,arrival,index):
 var count=clampi(ceili(length/.073),32,230)
 # A second visit from the same standing spot can involve a turn
 # with no translation. A zero-length curve has no sampling interval.
 if length<=.0001:
  var spin=Vector2(wrapf(arrival.x-initial.x,-PI,PI),arrival.y-initial.y)
  return PackedVector3Array([Vector3(initial.x,initial.y,0.),Vector3(initial.x+spin.x,arrival.y,.486+spin.length()*.499)])
 var star=PackedVector2Array()
 var focus=LOOKS[index][0]+Vector3.FORWARD.rotated(Vector3.UP,arrival.x)*1.548
 if index==0:focus=Vector3(0,1.31,-.584)
 var physical=index in [0,1,2,5,7,8,11]
 var previous=initial.x
 var turn=wrapf(arrival.x-previous,-PI,PI)
 var eye=PackedVector2Array()
 for i in count+1:
  var u=float(i)/count
  var pt=path.sample_baked(length*u)
  var delta=focus-pt
  var flat=Vector2(delta.x,delta.z).length()
  var aim=atan2(-delta.x,-delta.z)
  # A target directly underfoot gives a meaningless heading.
  if flat<.43:aim=previous
  previous+=wrapf(aim-previous,-PI,PI)
  var tilt=lerpf(.0,arrival.y,smoothstep(.0,1.,1.62/maxf(.2,flat)))
  star.append(Vector2(previous,tilt))
 var end_angle=previous+wrapf(arrival.x-previous,-PI,PI)
 var span=absf(end_angle-initial.x)
 if index==0 and span>=4.147:
  var seam=TAU*roundf((end_angle-initial.x)/TAU)
  for i in count+1:star[i].x-=seam
  end_angle-=seam
  span=absf(end_angle-initial.x)
 var use_gaze=physical and length>2.21 and span<4.147
 if use_gaze:turn=end_angle-initial.x
 var final=Vector2(initial.x+turn,arrival.y)
 for i in count+1:
  var u=float(i)/count
  var linear=initial.lerp(final,u)
  if use_gaze:
   var interest=initial.lerp(star[i],smoothstep(.0,.338,u))
   interest=interest.lerp(final,smoothstep(.757,1.,u))
   linear=linear.lerp(interest,.867 if index==0 else .634)
  eye.append(linear)
 var result=PackedVector3Array()
 var elapsed=0.
 var last=eye[0]
 for i in count+1:
  var view=Vector2.ZERO
  var radius=mini(roundi(count*.098),mini(i,count-i))
  for j in range(-radius,radius+1):
   view+=eye[i+j]*(radius+1-absi(j))
  view/=float((radius+1)*(radius+1))
  if i>0:
   var translation=length/float(count)*.253
   var rotation=view.distance_to(last)*.499
   elapsed+=sqrt(translation*translation+rotation*rotation)+.486/count
  result.append(Vector3(view.x,view.y,elapsed))
  last=view
 return result

# A short move beside the telescope never needs to follow the direction
# of the stairs. In particular, the shortest look back up from the floor
# must go straight to the instrument, with no turn toward the rail.
func itinerary(path,length,initial,arrival,index):
 var a=path.get_point_position(0)
 var b=path.get_point_position(path.point_count-1)
 if !upper_end(a,b) or (Steps.region(a)==Steps.GALLERY and Steps.region(b)==Steps.GALLERY) or length<.584:
  return level_view(path,length,initial,arrival,index)
 var turns=tour(path,length,initial,arrival)
 # The winding flight has to pay for each turn along the way. An arrival
 # facing the same way as the start may involve a complete revolution.
 var result=PackedVector3Array([Vector3(initial.x,initial.y,.0)])
 var previous=a
 var elapsed=.0
 var count=turns.size()-1
 for i in range(1,count+1):
  var current=path.sample_baked(length*float(i)/count)
  var rise=current.y-previous.y
  var pace=length/count*.324
  var bend=turns[i].distance_to(turns[i-1])*.723
  elapsed+=sqrt(pace*pace+bend*bend+.238*rise*rise)+.412/count
  result.append(Vector3(turns[i].x,turns[i].y,elapsed))
  previous=current
 return result

func approach(views,portion):
 # A small ease at each end leaves most of a long walk at a steady pace.
 var edge=.206
 var t=clampf(portion,.0,1.)
 var u=t-.5*edge
 if t<edge:u=.5*t*t/edge
 elif t>1.-edge:u=1.-edge-.5*(1.-t)*(1.-t)/edge
 var last=views.size()-1
 var seconds=views[last].z*clampf(u/(1.-edge),.0,1.)
 var begin=0
 var end=last
 while end-begin>1:
  var mid=(begin+end)>>1
  if views[mid].z<seconds:begin=mid
  else:end=mid
 var blend=clampf(inverse_lerp(views[begin].z,views[end].z,seconds),0.,1.)
 var view=views[begin].lerp(views[end],blend)
 return Vector3(view.x,view.y,(begin+blend)/float(last))

func verify():
 var peak_yaw=0.
 var longest=0.
 var tested=0
 var failed=0
 var surface=Vector2(1920,1080)
 var previews=0
 for at in [LOOKS[3][0],Steps.tread(9),Steps.LOFT,LOOKS[8][0]]:
  for goal in LOOKS.size():
   var trace=trace_floor(at,goal,surface)
   var q=landmark(goal,surface)[0]
   if at.distance_to(q)<.035:
    if !trace.is_empty():failed+=1
    continue
   if trace.size()<2 or trace.size()>129 or trace.front()!=imprint(at) or trace.back()!=imprint(q):
    failed+=1
    continue
   previews+=1
 if !trace_floor(LOOKS[1][0],-1,surface).is_empty():failed+=1
 print("Survey tray ",previews," complete paths from four starting points ",failed==0)
 var key_path=route(Steps.LOFT,LOOKS[10][0])
 for k in range(-8,9):
  for pitch in [-1.41,-.286,.087,1.29]:
   if !test_crossing(key_path,Vector2(PI*k*.193,pitch),10,true):failed+=1
 if !test_crossing(key_path,Vector2(2.7565,-1.127),10,true):failed+=1
 print("From the wind rose to the telescope at 69 angles")
 var close=Vector3(-.037,1.227,.363)
 if settle(close,.17,false,false)!=close:failed+=1
 for rate in [8.,24.,60.,144.]:
  for base in [LOOKS[0][0],LOOKS[3][0],Steps.tread(9),Steps.LOFT]:
   var pos=base
   var floor=Steps.ground(pos)
   for j in range(int(rate)):pos=settle(pos,1./rate,false,true)
   if absf(pos.y-floor-1.17)>.001:failed+=1
   for j in range(int(rate)):pos=settle(pos,1./rate,false,false)
   if absf(pos.y-floor-1.68)>.0001 or adjusting:failed+=1
   if settle(close,.034,false,false)!=close:failed+=1
 print("Return to standing at four rates on floor, stair and upper gallery ",failed==0)
 for i in LOOKS.size():
  var same=LOOKS[i]
  var stop=route(same[0],same[0])
  var landing=Vector2(same[1],same[2])
  var course=itinerary(stop,stop.get_baked_length(),landing+Vector2(-.784,.36),landing,i)
  var turn=approach(course,1.)
  if !turn.is_finite() or Vector2(turn.x,turn.y).distance_to(landing)>.00001 or absf(turn.z-1.)>.00001:failed+=1
 print("Turn in place at ",LOOKS.size()," landmarks ",failed==0)
 for a in LOOKS:
  for b in LOOKS:
   if a==b:continue
   tested+=1
   var path=route(a[0],b[0])
   if path==null:
    print("No route ",a[0]," ",b[0]," valid ",clear(a[0])," ",clear(b[0]))
    failed+=1
    continue
   var count=ceili(path.get_baked_length()/.015)
   if upper_end(a[0],b[0]):
    if !test_crossing(path,Vector2(a[1],a[2]),LOOKS.find(b),false):failed+=1
   else:
    var last=Vector3(a[1],a[2],.0)
    var n=LOOKS.find(b)
    var views=level_view(path,path.get_baked_length(),Vector2(a[1],a[2]),Vector2(b[1],b[2]),n)
    var duration=maxf(.61,views[views.size()-1].z)
    longest=maxf(longest,duration)
    for j in range(241):
     var next=approach(views,j/240.)
     var angular=Vector2(next.x-last.x,next.y-last.y).length()*240./duration
     peak_yaw=maxf(peak_yaw,angular)
     if angular>2.72 or next.z<last.z-.00001 or next.z>1.00001:
      print("Turn out of range ",j," ",angular," ",next)
      failed+=1
      break
     last=next
    if absf(last.z-1.)>.0001 or absf(wrapf(last.x-b[1],-PI,PI))+absf(last.y-b[2])>.001:failed+=1
    if a==LOOKS[3] and b==LOOKS[0]:
     print("Balcony to desk ",duration," seconds")
     for j in range(1,10):
      var v=approach(views,j*.1)
      var point=path.sample_baked(path.get_baked_length()*v.z)
      var aim=Vector3(0,1.31,-.584)-point
      var off=absf(wrapf(atan2(-aim.x,-aim.z)-v.x,-PI,PI))
      print("Desk at ",j," ",point," deviation ",rad_to_deg(off))
      if j>=5 and off>.76:failed+=1
   for i in count+1:
    var spot=path.sample_baked(path.get_baked_length()*float(i)/count)
    if !clear(spot):
     print("Obstruction ",spot)
     failed+=1
     break
 print("Peak angular rate on level ground ",rad_to_deg(peak_yaw)," degrees/s. Longest ",longest," seconds.")
 print("Routes tested ",tested,", failed ",failed)
 return door_saves() and shelf_saves() and inspect_heights() and failed==0

func sight(path,distance,length):
 var left=path.sample_baked(maxf(.0,distance-.63))
 var right=path.sample_baked(minf(distance+.63,length))
 var front=right-left
 var flat=Vector2(front.x,front.z).length()
 return Vector2(atan2(-front.x,-front.z),-.172+.48*atan2(front.y,flat))

# Construct an unwrapped line of sight once. A turn through south must not
# change which side of the staircase the viewer is looking towards.
func tour(path,length,initial,arrival):
 var headings=PackedVector2Array()
 var smooth=PackedVector2Array()
 var previous=initial.x
 var count=clampi(ceili(length/.071),60,440)
 for i in count+1:
  var aim=sight(path,length*i/count,length)
  previous+=wrapf(aim.x-previous,-PI,PI)
  headings.append(Vector2(previous,aim.y))
 arrival.x=previous+wrapf(arrival.x-previous,-PI,PI)
 # The first and final easing intervals turn toward the route and then
 # toward the landmark. Blend before filtering to remove small reversals.
 for i in count+1:
  var u=float(i)/count
  var eye=initial.lerp(headings[i],smoothstep(.0,.213,u))
  headings[i]=eye.lerp(arrival,smoothstep(.772,1.,u))
 for i in count+1:
  var eye=Vector2.ZERO
  var span=mini(6,mini(i,count-i))
  for j in range(-span,span+1):
   eye+=headings[i+j]*(span+1-absi(j))
  smooth.append(eye/float((span+1)*(span+1)))
 return smooth

func test_crossing(path,initial,index,direct):
 var shot=LOOKS[index]
 var finish=Vector2(shot[1],shot[2])
 var length=path.get_baked_length()
 var views=itinerary(path,length,initial,finish,index)
 var duration=maxf(.61,views[views.size()-1].z)
 var max_speed=.0
 var worst=.0
 var total=.0
 var previous=Vector3(initial.x,initial.y,.0)
 var count=ceili(duration*144.)
 for tick in range(1,count+1):
  var next=approach(views,float(tick)/count)
  var swing=Vector2(next.x-previous.x,next.y-previous.y).length()
  if next.z<previous.z-.00001 or next.z>1.00001:return false
  max_speed=maxf(max_speed,(next.z-previous.z)*length*count/duration)
  worst=maxf(worst,swing*count/duration)
  total+=swing
  previous=next
 if direct:
  var expected=Vector2(wrapf(finish.x-initial.x,-PI,PI),finish.y-initial.y).length()
  if absf(total-expected)>.0008:return false
 if absf(previous.z-1.)>.001 or absf(wrapf(previous.x-finish.x,-PI,PI))+absf(previous.y-finish.y)>.001:return false
 var floor_limit=2.551 if direct else 2.116
 if worst>floor_limit or max_speed>4.3 or duration>=19.:
  print("Check guided turn ",index," ",length," m ",duration," s ",worst," rad/s ",max_speed," m/s")
  return false
 if direct and absf(initial.x-2.7565)<.0001:
  print("From looking down to the star table ",duration," s, maximum ",rad_to_deg(worst)," degrees/s, total ",rad_to_deg(total))
 return true

func inspect_heights():
 var failed=0
 var checked=0
 var paths=[]
 for i in 19:
  for side in [Steps.INNER+.012,Steps.RADIUS,Steps.OUTER-.012]:
   paths.append(Steps.tread(float(i),side))
 for x in [2.91,4.081,4.973]:
  for z in [.11,1.823,3.19]:
   var pos=Vector3(x,Steps.EYE+Steps.CLIMB,z)
   if clear(pos):paths.append(pos)
 # Sweep both shoulders of the column, the rail and any pose saved in
 # its old footprint. The straight chord through it must be rejected.
 for x in [2.88,3.03,3.417,3.532,3.648,3.915,4.144,4.355,4.551]:
  for z in [2.312,2.755,2.863,3.153,3.24]:
   var from=Vector3(x,Steps.EYE+Steps.CLIMB,z)
   var p=Steps.clear_post(from)
   if !clear(p) or p.distance_to(from)>.532:failed+=1
   if clear(from) and Vector2(x,z).distance_to(Steps.ORIGIN)<Steps.SHAFT:failed+=1
   paths.append(p)
 for p in paths:
  if !clear(p):failed+=1
  for target in [LOOKS[0][0],LOOKS[3][0],LOOKS[9][0]]:
   var path=route(p,target)
   if !path:
    print("Missing stair route ",p)
    failed+=1
    continue
   checked+=1
   var n=ceili(path.get_baked_length()/.036)
   var last=p
   for j in n+1:
    var spot=path.sample_baked(path.get_baked_length()*float(j)/n)
    if !clear(spot) or absf(Steps.ground(spot)-Steps.ground(last))>.111:
     print("Stair route interrupted ",spot," between ",p," and ",target)
     failed+=1
     break
    last=spot
 var prior=Steps.RAIL
 var reached=0
 for sign_v in [1,-1]:
  for j in 181:
   var step=(j if sign_v>0 else 180-j)*.1
   var spot=Steps.tread(step)
   var delta=(spot-prior)*Vector3(1.,0.,1.)
   prior=walk(prior,delta)
   if prior.distance_to(spot)>.013:
    print("Manual step ",step," left ",prior," expected ",spot)
    failed+=1
    break
   reached+=1
 for j in 50:
  var toward=Steps.tread(j*.36)
  var side=Vector3(toward.x-Steps.ORIGIN.x,0.,toward.z-Steps.ORIGIN.y).normalized()
  for s in [-1,1]:
   var pos=toward
   for k in 8:
    var q=walk(pos,side*s*.146)
    if !clear(q) or absf(q.y-pos.y)>.17:failed+=1
    pos=q
 print("Interrupted stair routes ",checked," continuous step samples ",reached," failed ",failed)
 return failed==0
