extends RefCounted
# Inspect the actual geometry. Change the shape of the view through the
# near plane without translating the eye or touching the saved heading.
const NORMAL=68.
const LIMIT=12.
const NOTCH=1.496
var width=1.
var centre=Vector2.ZERO
var goal=1.
var shift=Vector2.ZERO
var origin=Vector2.ZERO
var start=1.
var clock=.0
var length=.0
var aspect=.0

func open():
 return width<.99999 or goal<.99999

func normal(cam):
 if !open() and length<=.0 and cam.projection!=Camera3D.PROJECTION_FRUSTUM:return
 goal=1.
 width=1.
 shift=Vector2.ZERO
 centre=Vector2.ZERO
 length=.0
 clock=.0
 cam.set_perspective(NORMAL,cam.near,cam.far)
 report()

func adjust(steps,point,full=false,centre_it=false):
 var aim=clampf(goal/pow(NOTCH,steps),1./LIMIT,1.)
 if full:aim=1. if goal<.9999 else .222
 if is_equal_approx(goal,aim):return
 # A new notch can arrive before the previous one has settled.
 # Anchor the new trip at the visible pixel, even in that case.
 origin=centre
 start=width
 goal=1. if aim>.99999 else aim
 var reach=Vector2.ONE*(1.-goal)*.5
 var focal=point.clamp(Vector2.ZERO,Vector2.ONE)-Vector2.ONE*.5
 shift=(origin+focal*(width if centre_it else width-goal)).clamp(-reach,reach)
 clock=.0
 length=.131+.083*absf(log(width/goal))

func tick(cam,size,dt):
 if !open() and length<=.0:return
 if clock<length:
  clock=minf(clock+dt,length)
  var u=smoothstep(.0,length,clock)
  if clock==length:
   width=goal
   centre=shift
  else:
   width=exp(lerpf(log(start),log(goal),u))
   var v=(width-start)/(goal-start) if absf(goal-start)>.00001 else u
   centre=origin.lerp(shift,v)
 elif aspect==size.aspect():return
 if width>=.99999 and goal>=.99999:
  normal(cam)
  return
 aspect=size.aspect()
 var h=2.*tan(deg_to_rad(NORMAL*.5))*cam.near
 cam.set_frustum(h*width,centre*Vector2(aspect,-1.)*h,cam.near,cam.far)

 if clock==length:report()

func report():
 if OS.get_environment("WESTLANDS_LAB")=="1":print("WESTLANDS_GLASS ",roundi(100./width))

func event(r,e):
 if e is InputEventMouseButton and e.pressed:
  match e.button_index:
   MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_MIDDLE:
    if r.moving:r.stop_flight()
    r.chosen=-1
    var detent=e.factor if e.factor>.0 else 1.
    var uv=Vector2(.5,.5) if r.walking else e.position/r.get_viewport().get_visible_rect().size
    adjust(detent if e.button_index==MOUSE_BUTTON_WHEEL_UP else -detent,uv,e.button_index==MOUSE_BUTTON_MIDDLE)
    return true
 if e is InputEventKey and e.pressed and !e.echo:
  match e.keycode:
   KEY_Z,KEY_PLUS,KEY_EQUAL,KEY_KP_ADD,KEY_MINUS,KEY_KP_SUBTRACT:
    if r.moving:r.stop_flight()
    var uv=Vector2(.5,.5)
    var size=r.get_viewport().get_visible_rect().size
    var selected=r.chosen>=0 and r.in_frame(r.targets[r.chosen][0])
    if !r.walking or selected:
     var at=r.get_viewport().get_mouse_position() if e.keycode==KEY_Z else size*.5
     if selected:
      at=r.cam.unproject_position(r.targets[r.chosen][0])
     if at.x>0. && at.x<size.x && at.y>0. && at.y<size.y:uv=at/size
    adjust(-1. if e.keycode in [KEY_MINUS,KEY_KP_SUBTRACT] else 1.,uv,e.keycode==KEY_Z,selected)
    return true
   KEY_ESCAPE:
    if open():
     adjust(-24.,Vector2(.5,.5))
     return true
 return false

# In Godot 4.4.1 project_ray_normal assumes a symmetric view. Use the
# actual near plane offset so a mark on a tilted dial stays under the mouse.
func ray(cam,pos,size):
 if cam.projection!=Camera3D.PROJECTION_FRUSTUM:return cam.project_ray_normal(pos)
 var uv=(pos/size-Vector2(.5,.5))*Vector2(size.aspect(),-1.)
 var p=uv*cam.size+cam.frustum_offset
 return (cam.get_camera_transform().basis*Vector3(p.x,p.y,-cam.near)).normalized()
