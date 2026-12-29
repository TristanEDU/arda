extends RefCounted
# A second view of the SAME scene. The reader's frame is a mesh in front of
# this camera. The user's application remains a separate native Wayland surface.
var room
var eye
var carving
var previous=""
var enabled=false
var viewport_size
var rising=-1
var start_pose
var start_angle=64.
var rest_pose
var hinge=Vector3.ZERO
var rest_angle=64.
var support=Transform3D.IDENTITY
var portable=false
var folding=false
var unfolded=1.
var moving_stand=false
var at_hearth=false
var screens_fire=false
var hovering=false

func lift(r,cmd,motion,arrived=false):
 var was_open=enabled
 change(r,cmd,true)
 if !enabled or r.locked:return
 moving_stand=motion
 at_hearth=motion and portable and r.cam.position.distance_to(Vector3(-4.,1.,0))<3.06
 if arrived or was_open or !motion:return
 rising=Time.get_ticks_msec()
 swing(rising,false)

func anchor(r,from_room):
 # A short lean towards the table, or a folding stand where the
 # reader is sitting by the hearth. Never move the traveller's eye.
 var table=Transform3D(Basis(Vector3.RIGHT,-.107),Vector3(0,1.636,.888))
 var head=r.cam.transform
 var close=head.origin.distance_to(table.origin)<.66 and head.basis.z.dot(table.basis.z)>.908
 portable=from_room and !close
 start_pose=head if from_room else table
 start_angle=r.cam.fov if from_room else 64.
 rest_pose=head if portable else table
 rest_angle=r.cam.fov if portable else 64.
 support=Transform3D.IDENTITY.scaled(Vector3.ONE*.486) if portable else Transform3D.IDENTITY
 eye.transform=rest_pose
 eye.fov=rest_angle
 eye.cull_mask=r.cam.cull_mask

func lower(now):
 if !enabled or !moving_stand or room.locked:
  shut()
  return
 if folding:return
 point(0)
 # Reverse a partial motion in place if the reader left early.
 unfolded=1. if rising<0 else clampf(float(now-rising)/401.,0.,1.)
 rising=now
 folding=true

func shut():
 rising=-1
 folding=false
 moving_stand=false
 at_hearth=false
 screens_fire=false
 if enabled:
  point(0)
  room.cam.make_current()
  carving.hide()
  enabled=false

func swing(now,finish):
 var t=1. if finish else clampf(float(now-rising)/401.,0.,1.)
 if folding:
  t=unfolded-float(now-rising)/284.
  if finish or t<=0.:
   shut()
   return
 var fraction=t*t*(3.-2.*t)
 var phase=1.-fraction
 eye.transform=start_pose.interpolate_with(rest_pose,fraction)
 eye.fov=lerpf(start_angle,rest_angle,fraction)
 # The lower rail turns about the two feet on the table.
 var tip=Basis(Vector3.RIGHT,.114*phase)
 var glide=Vector3(0,-1.218,.237)*phase
 var pivot=Transform3D(tip,hinge-tip*hinge+glide)
 # This hinge stays in world coordinates even while the reader leans in.
 carving.transform=eye.transform.affine_inverse()*rest_pose*support*pivot
 if !folding and t>=1.:
  eye.transform=rest_pose
  eye.fov=rest_angle
  carving.transform=support
  rising=-1

func change(r,cmd,from_room=false):
 if cmd=="lectern off":
  shut()
  return
 if rising>=0:swing(0,true)
 var args=cmd.split(" ",false)
 if args.size() not in [5,6,7]:return
 var rect=[]
 for i in range(1,5):
  if !args[i].is_valid_int():return
  rect.append(float(args[i])*.0001)
 if minf(rect[2],rect[3])<.241 or maxf(rect[2],rect[3])>.91:return
 var gutter=-1.
 var spine=0.
 if args.size()>=6:
  if !args[5].is_valid_int():return
  gutter=float(args[5])*.0001
  if gutter<0. or gutter>minf(.096,rect[2]*.14):return
 if args.size()==7:
  if gutter<=0. or !args[6].is_valid_int():return
  spine=float(args[6])*.0001
  if 2.*absf(spine)+gutter>=rect[2]:return
 room=r
 room.stop_flight()
 room.release()
 room.chosen=-1
 room.velocity=Vector3.ZERO
 if !eye:
  eye=Camera3D.new()
  room.add_child(eye)
  eye.near=.035
  eye.environment=room.cam.environment
 if !enabled:anchor(r,from_room)
 var plan=cmd+(" stand " if portable else " table ")+str(rest_angle)
 if previous!=plan or viewport_size!=room.get_viewport().get_visible_rect().size:
  previous=plan
  if carving:carving.queue_free()
  carving=Node3D.new()
  eye.add_child(carving)
  build(rect,gutter,spine)
 carving.transform=support
 enabled=true
 carving.show()
 eye.make_current()
 screens_fire=portable and shade(Rect2(rect[0],rect[1],rect[2],rect[3]))

func shade(box):
 # Only the coals and the wash of light may be outside the reading
 # surface. If a turn reveals the rising flame, trace it in full.
 for x in [-4.48,-3.878]:
  for y in [.878,1.586]:
   for z in [-.908,.823]:
    var p=Vector3(x,y,z)
    if eye.is_position_behind(p) or !box.has_point(eye.unproject_position(p)/viewport_size):
     return false
 return true

# Make the bevels and insets in thousandths of the compositor's output height.
# Each vertex is then projected backwards to its actual depth along the ray.
# This keeps the carvings exactly registered to the app even with a deep lip.
const DEPTH=.938
const STRIPS=[[.004,.249],[.258,.487],[.504,.744],[.757,.997],[.0,1.]]
var vertices=PackedVector3Array()
var normals=PackedVector3Array()
var maps=PackedVector2Array()
var axes=PackedVector2Array()
var veneers=PackedColorArray()
var triangles=PackedInt32Array()
var finish
var daylight=.5
var lens=0.
var marks=[]
var stone=false
var active_key=0

func sky(hour):
 daylight=hour
 if finish:finish.set_shader_parameter("daylight",hour)

func point(key):
 hovering=key!=0
 if !finish:return
 # Retain the original three plate codes, with 7 and 8 for the clasp.
 var id=4 if key>=7 else (key if key<=3 else key-3)
 var down=key==8 or key in [4,5,6]
 finish.set_shader_parameter("selected",float(id))
 finish.set_shader_parameter("pressed",float(id if down else 0))
 for i in marks.size():
  marks[i].position.y=-.003 if down and id==i+1 else 0.

func dot_at(x,y,z):
 var depth=DEPTH-z*.001
 return Vector3(x*lens*depth,-y*lens*depth,-depth)

func stamp(org,pt,z,n,grain,uv,wear,metal):
 var actual=org+pt
 vertices.append(dot_at(actual.x,actual.y,z))
 normals.append(n.normalized())
 maps.append(uv)
 axes.append(grain*.5+Vector2(.5,.5))
 veneers.append(Color(wear,metal,1. if stone else 0.,.25*active_key))

func face(a,b,c):
 triangles.append(a)
 triangles.append(b)
 triangles.append(c)

func board(x,y,w,h,z,strip,radius=6.,slope=3.,metal=0.,angle=0.):
 var origin=Vector2(x,y)
 var across=Vector2.RIGHT.rotated(angle)
 var half=Vector2(w,h)*.5
 var arc=minf(minf(half.x,half.y),radius)
 var lip=minf(slope,arc*.85)
 var tex=STRIPS[strip]
 var seg=8 if arc>5 else 3
 var count=(seg+1)*4
 var rows=[[0.,-1.61,.09,-.37],[.09,-.58,.38,.22],[.34,-.217,.89,.86],[.69,-.039,.94,1.87],[1.,0.,.51,34.]]
 for rung in rows.size():
  var val=rows[rung]
  var a=vertices.size()
  for k in 4:
   var corner=Vector2(1. if k==0 or k==3 else -1.,1. if k<2 else -1.)
   var centre=(half-Vector2(arc,arc))*corner
   for j in seg+1:
    var rad=Vector2.from_angle((k+float(j)/seg)*PI*.5)
    var local=centre+rad*(arc-val[0]*lip)
    var grid=local/(half*2.)+Vector2(.5,.5)
    var uv=Vector2(.001+.998*grid.x,lerpf(tex[0],tex[1],grid.y))
    var dir=rad.rotated(angle)
    stamp(origin,local.rotated(angle),z+val[1]*lip,Vector3(dir.x,-dir.y,val[3]),across,uv,val[2],metal)
  if rung>0:
   for i in count:
    var nxt=(i+1)%count
    face(a-count+i,a-count+nxt,a+nxt)
    face(a-count+i,a+nxt,a+i)
 var middle=vertices.size()
 stamp(origin,Vector2.ZERO,z,Vector3.BACK,across,
  Vector2(.5,(tex[0]+tex[1])*.5),.51,metal)
 for i in count:face(middle,middle-count+i,middle-count+(i+1)%count)

func finish_mesh():
 var mesh=ArrayMesh.new()
 var content=[]
 content.resize(Mesh.ARRAY_MAX)
 content[Mesh.ARRAY_VERTEX]=vertices
 content[Mesh.ARRAY_NORMAL]=normals
 content[Mesh.ARRAY_TEX_UV]=maps
 content[Mesh.ARRAY_TEX_UV2]=axes
 content[Mesh.ARRAY_COLOR]=veneers
 content[Mesh.ARRAY_INDEX]=triangles
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,content)
 var ob=MeshInstance3D.new()
 ob.mesh=mesh
 ob.material_override=finish
 ob.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 carving.add_child(ob)
 vertices.clear()
 normals.clear()
 maps.clear()
 axes.clear()
 veneers.clear()
 triangles.clear()
 return ob

# The pad stays in place while the native surface fades, is put away,
# or is refit around a resize.
func blotter(cx,cy,w,h):
 board(cx,cy,w+4.,h+4.,-4.,4,7.,1.9)
 var stock=ShaderMaterial.new()
 stock.shader=preload("res://blotter.gdshader")
 stock.set_shader_parameter("paper",preload("res://valley-ink.png"))
 stock.set_shader_parameter("extent",Vector2(w,h))
 var pad=finish_mesh()
 pad.material_override=stock

func eyelet(x,y,z,d):
 board(x,y,d,d,z,3,d*.5,d*.28,.84)
 board(x,y,d*.81,d*.81,z+1.9,3,d*.41,d*.094,.28)
 board(x,y,d*.65,d*.65,z+3.,3,d*.33,d*.095,.94)
 stone=true
 board(x,y,d*.478,d*.478,z+7.,3,d*.239,d*.206)
 stone=false

# A pair of oak leaves held together by three barrel hinges. The joint
# is measured from the outer edges of the real native windows.
func binding(x,y,gap,h):
 var stock=clampf(gap,14.,56.)
 board(x,y,h+8.,stock+11.,0.,3,5.,2.,.53,PI*.5)
 board(x,y,h+4.,stock*.87,2.,1,5.,2.,.1,PI*.5)
 for side in [-1.,1.]:
  board(x+side*stock*.396,y,2.7,h+10.,3.7,3,1.2,.79,.91)
  eyelet(x,y+side*h*.234,4.,stock*.6)
 for at in [-.419,.0,.419]:
  var t=y+h*at
  board(x,t,stock*.78,78.,5.,3,6.,3.,.63)
  board(x,t,stock*.64,85.,7.,2,7.,3.,.18)
  for n in [-1.,0.,1.]:
   # The outer two leaves turn on the same pin as the inner tongue.
   var sign=-1. if n else 1.
   var r=t+n*22.
   board(x+sign*stock*.21,r,stock*.49,19.,8.,3,4.,1.6,.64)
   board(x+sign*stock*.338,r,4.3,4.3,10.,3,2.1,1.39,.96)
   board(x,r,stock*.314,21.2,13.,3,4.,3.36,.88)
  for side in [-1.,1.]:
   board(x,t+side*35.,stock*.393,6.,14.,3,3.,2.,.81)
   board(x,t+side*41.,stock*.21,7.,13.,3,3.,1.5,.53)

func build(uv,gutter=-1.,spine=.0):
 viewport_size=room.get_viewport().get_visible_rect().size
 var aspect=viewport_size.aspect()
 lens=2.*tan(deg_to_rad(eye.fov*.5))*.001
 finish=ShaderMaterial.new()
 finish.shader=preload("res://marquetry.gdshader")
 finish.set_shader_parameter("marquetry",preload("res://willow.png"))
 finish.set_shader_parameter("scratches",preload("res://brown_leather_normal.jpg"))
 finish.set_shader_parameter("daylight",daylight)
 marks=[]
 active_key=0
 var cx=(uv[0]+uv[2]*.5-.5)*1000.*aspect
 var cy=(uv[1]+uv[3]*.5-.5)*1000.
 var width=uv[2]*1000.*aspect
 var height=uv[3]*1000.
 var top=cy-height*.5
 var bottom=cy+height*.5
 hinge=dot_at(cx,bottom+154.,3.)
 var panel=minf(846.,width*.82)
 blotter(cx,cy,width,height)
 # A narrow bevel seats the pad inside the stand.
 board(cx,cy,width+93.,height+85.,-31.,3,19.,9.)
 board(cx,cy,width+26.,height+22.,-12.,3,12.,3.,.41)
 if gutter>0.:binding(cx+spine*1000.*aspect,cy,gutter*1000.*aspect,height)
 for side in [-1.,1.]:
  var x=cx+side*(width*.5+27.)
  board(x,cy,58.,height+109.,-3.,3,13.,6.)
  board(x,cy,46.,height+82.,1.,3,15.,4.,.67)
  for end in [-1.,1.]:
   var at_y=cy+(height*.25+4.)*end
   board(x,at_y,height*.5+16.,42.,8.,1,6.,2.,0.,end*PI*.5)
   var pin_y=cy+end*(height*.464)
   for pin in [-1.,1.]:board(x+pin*16.,pin_y,4.,4.,11.,3,2.,1.,.88)
  eyelet(x,cy,14.,24.)
  var foot=cx+side*(width*.5-94.)
  if portable:
   board(foot,bottom+207.,64.,267.,-17.,3,14.,4.,0.,-side*.071)
   board(foot,bottom+217.,42.,244.,-10.,1,7.,2.,.09,-side*.071)
   for pin in [-1.,1.]:board(foot+pin*14.,bottom+172.,7.,7.,-6.,3,3.5,1.5,.88)
  board(foot,bottom+79.,68.,141.,-9.,3,23.,7.)
  board(foot,bottom+91.,63.,44.,-3.,1,10.,3.)
  for t in 3:
   board(foot,bottom+113.+11.*t,79.+8.*t,13.,2.,3,6.,3.,.72 if t!=1 else .14)
  board(foot,bottom+147.,117.,16.,3.,3,8.,5.)
  for k in [-1.,1.]:
   board(foot+21.*k,bottom+102.,5.,5.,1.,3,2.5,1.5,.76)
 for end in [-1.,1.]:
  var y=cy+end*(height*.5+27.)
  board(cx,y,width+92.,58.,-5.,3,10.,6.)
  board(cx,y,width+84.,47.,5.,3,9.,4.,.75)
  var middle=minf(392.,width*.44) if end<0. else panel
  var edge=(width-middle+54.)*.5
  for side in [-1.,1.]:
   board(cx+side*(middle+edge)*.5,y,edge+38.,40.,9.,1,11.,2.,0.,0. if side<0. else PI)
  if end<0.:
   board(cx,y-4.,middle+19.,65.,11.,3,19.,6.,.59)
   board(cx,y-4.,middle+7.,58.,15.,0,15.,2.8)
   if gutter>=0.:
    var span=minf(245.,width*.33)
    board(cx,y-4.,span+11.,52.,17.,3,18.,3.,.75)
    for side in [-1.,1.]:eyelet(cx+side*(span*.5+8.),y-4.,21.,19.)
  for side in [-1.,1.]:
   var x=cx+side*(width*.5+27.)
   board(x,y,65.,65.,16.,3,23.,6.,.89,PI*.25)
   board(x,y,56.,56.,19.,3,19.,4.,.23,PI*.25)
   eyelet(x,y,22.,44.)
   for dx in [-1.,1.]:
    for dy in [-1.,1.]:
     board(x+dx*20.,y+dy*20.,5.,5.,23.,3,2.5,1.6,.83)
 # One floating clamp spans the two shoulders of the lower rail. The
 # openings and centres correspond to the three 'slip' type runs in QML.
 var line=bottom+46.
 board(cx,line,panel+82.,59.,11.,3,27.,6.,.85)
 board(cx,line,panel+36.,74.,14.,3,19.,5.)
 board(cx,line,panel+13.,62.,18.,3,11.,2.,.47)
 for side in [-1,1]:eyelet(cx+side*(panel*.5+21.),line,16.,29.)
 finish_mesh()
 var step=panel/3.
 for i in 3:
  active_key=i+1
  board(cx+(i-1)*step,line,step-6.,55.,23.,2,13.,3.)
  marks.append(finish_mesh())
 if gutter>=0.:
  active_key=4
  board(cx,top-31.,minf(245.,width*.33),44.,20.,2,15.,3.)
  marks.append(finish_mesh())
 active_key=0
