extends Control
## A selection is (opening, slot), never a current MRU index. The shell
## owns the actual windows. The scene knows only stamp numbers and holes.
const COUNT=6
const DIM=Color("160f0c")
const TARGET=Vector3(-.084,1.576,.969)
const ROTATION=-1.18
var world
var oak
var eye=Camera3D.new()
var player=AudioStreamPlayer.new()
var rustle=AudioStreamPlayer.new()
var ticket=0
var waiting=0
var kinds=[]
var slot=-1
var first=0
var time=.0
var closing=false
var nearby=false
var pivot
var lens=68.
var lift=[.0,.0,.0,.0,.0,.0]
var edges=[]
var settled=false
var last=""
var active=false
var needs_page=false
var pending=[]
var accepting_until=0
var transfer_until=0
var regain=false

func install(r,casework):
 world=r
 oak=casework
 visible=false
 mouse_filter=MOUSE_FILTER_IGNORE
 world.add_child(self)
 eye.environment=r.cam.environment
 eye.near=.031
 world.add_child(eye)
 for sound in [player,rustle]:
  sound.volume_db=-100.
  world.add_child(sound)
 rustle.stream=preload("res://unseal.ogg")

func mix(audible):
 for p in [player,rustle]:
  if !audible or world.mute or world.locked or world.covered or world.quitting or world.levels[1]*world.world_gain<=0:
   if p.playing:p.stop()
   p.volume_db=-100.
  else:
   p.volume_db=linear_to_db(world.levels[1]*world.world_gain*(.86 if p==player else .54))

func cue(opening):
 if world.smoke or player.volume_db< -90.:return
 player.stream=preload("res://pull.ogg") if opening else preload("res://push.ogg")
 player.play()

func paper():
 if !world.smoke and rustle.volume_db> -90 and !rustle.playing:rustle.play()

func message(value):
 if world.desktop:print("WESTLANDS_TRAY ",ticket," ",value)
 if OS.get_environment("WESTLANDS_LAB")=="1" and !value.begins_with("place "):
  print("WESTLANDS_SLIP ",ticket," ",value)

func request():
 if !world.locked:waiting=Time.get_ticks_msec()+2100

func begin():
 world.stop_flight()
 world.resume()
 world.focus=-1
 world.chosen=-1
 world.idle_time=.0
 world.cursor.hide()
 world.hint.hide()
 world.status.hide()
 for marker in world.marks:marker.hide()
 ticket+=1
 visible=true
 active=false
 needs_page=false
 pending=[]
 accepting_until=Time.get_ticks_msec()+1150
 transfer_until=0
 regain=false
 time=.0
 closing=false
 settled=false
 slot=-1
 first=0
 last=""
 kinds=[]
 lift.fill(.0)
 edges=[]
 pivot=world.cam.get_camera_transform()
 lens=world.cam.fov
 # Lean in when already seated. Fade across distant walls for instant access.
 nearby=pivot.origin.distance_to(TARGET)<1.41 and pivot.origin.z>.275 and pivot.basis.z.z>.65
 eye.transform=pivot
 eye.fov=lens
 eye.make_current()
 oak.present([])
 oak.travel(.0)
 message("open")
 mix(world.get_window().has_focus())
 cue(true)
 queue_redraw()

func leave():
 waiting=0
 if !visible:return
 if !closing:message("close")
 visible=false
 eye.clear_current(false)
 world.cam.make_current()
 oak.travel(.0)
 oak.present([])
 world.idle_time=.0
 if !closing:player.stop()
 rustle.stop()
 pending=[]
 regain=false
 kinds=[]
 slot=-1
 first=0
 edges=[]
 active=false

func shut():
 if closing:return
 closing=true
 message("close")
 cue(false)

func is_live(index):
 return index>=0 and index<kinds.size() and kinds[index]>=0

func receive(cmd):
 if !visible or closing:return
 var info=cmd.split(" ",false)
 if info.size()<2 or !info[1].is_valid_int() or info[1].to_int()!=ticket:return
 if info[0]=="stow":
  leave()
  return
 if info[0]!="slips":return
 var fresh=[]
 for i in range(2,info.size()):
  if !info[i].is_valid_int():return
  var n=info[i].to_int()
  if n< -1 or n>=12:return
  fresh.append(n)
 if active:
  if fresh==kinds or fresh.size()<kinds.size():return
  for i in kinds.size():
   if kinds[i]==-1 and fresh[i]!=-1:return
 kinds=fresh
 if !active:
  active=true
  slot=0 if is_live(0) else -1
  first=0
 if slot>=0 and !is_live(slot):
  slot=-1
  pending=[]
  message("vacant")
 refresh()
 var early=pending
 pending=[]
 for key in early:
  if Time.get_ticks_msec()>accepting_until:break
  respond(key)
  if key.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_E,KEY_D] or key.shift_pressed and key.keycode>=KEY_0 and key.keycode<=KEY_9:break

func refresh():
 oak.present(kinds.slice(first,first+COUNT))
 for j in COUNT:
  if is_live(first+j):oak.pose(j,smoothstep(.0,1.,lift[j]))
 last=""
 needs_page=true
 edges=[]

func choose(i):
 if !is_live(i):return
 var page=i-i%COUNT
 if page!=first:
  first=page
  lift.fill(.0)
  refresh()
 if slot!=i:
  slot=i
  paper()
  last=""

func step(direction):
 if !kinds.size():return
 var start=slot if is_live(slot) else first+(-1 if direction>0 else COUNT)
 for i in kinds.size():
  var target=posmod(start+(i+1)*direction,kinds.size())
  if is_live(target):
   choose(target)
   return

func leaf(direction):
 if kinds.size()<=COUNT:return
 var count=ceili(kinds.size()/float(COUNT))
 var page=floori(first/float(COUNT))
 for i in count:
  var base=posmod(page+(i+1)*direction,count)*COUNT
  for k in COUNT:
   if is_live(base+k):
    choose(base+k)
    return

func action(verb,destination=0):
 if !is_live(slot) or closing:return
 if verb=="move":transfer_until=Time.get_ticks_msec()+420
 message(verb+" "+str(slot)+" "+str(destination))

# Moving the only window out of a workspace can cause a brief leave and
# re-enter even though the same desk is still on screen. Accept no input
# on a vacant seat. A new app, the book, or the lock still closes at once.
func transient_blur():
 if !visible or closing or transfer_until<=Time.get_ticks_msec():return false
 regain=true
 return true

func hit(point):
 if !settled or needs_page or closing:return -1
 for i in edges.size():
  if is_live(first+i) and Geometry2D.is_point_in_polygon(point,edges[i]):return first+i
 return -1

func respond(event):
 if closing:
  if event is InputEventKey and event.pressed and !event.echo:
   leave()
   return event.keycode in [KEY_J,KEY_ESCAPE]
  return true
 if event is InputEventKey and event.pressed and !event.echo:
  var key=event.keycode
  # Preserve a quick selection followed by Enter in order. Never let a
  # late reply from another opening decide which window should resume.
  if !active and (key in [KEY_ENTER,KEY_KP_ENTER,KEY_E,KEY_D,KEY_TAB,KEY_BACKTAB,KEY_LEFT,KEY_RIGHT,KEY_DOWN,KEY_UP,KEY_PAGEUP,KEY_PAGEDOWN] or key>=KEY_0 and key<=KEY_9):
   if pending.size()<12 and Time.get_ticks_msec()<accepting_until:pending.append(event)
   return true
  match key:
   KEY_ESCAPE,KEY_J:shut()
   KEY_TAB,KEY_BACKTAB,KEY_LEFT,KEY_RIGHT:
    step(-1 if event.shift_pressed or key in [KEY_BACKTAB,KEY_LEFT] else 1)
   KEY_UP,KEY_DOWN:
    var target=slot+(-3 if key==KEY_UP else 3)
    if is_live(slot) and is_live(target):choose(target)
    else:step(-1 if key==KEY_UP else 1)
   KEY_PAGEUP,KEY_PAGEDOWN:leaf(-1 if key==KEY_PAGEUP else 1)
   KEY_ENTER,KEY_KP_ENTER,KEY_E:action("resume")
   KEY_D:action("desk")
   KEY_M:world.toggle_audio()
   KEY_R:world.open_leaf("roads")
   KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,KEY_0:
    var n=10 if key==KEY_0 else key-KEY_1+1
    if event.shift_pressed:action("move",n)
    elif n<=COUNT:choose(first+n-1)
   KEY_W,KEY_A,KEY_S,KEY_SLASH,KEY_HOME,KEY_BACKSPACE,KEY_T,KEY_O,KEY_H:
    leave()
    return false
 elif event is InputEventMouseButton and event.pressed:
  match event.button_index:
   MOUSE_BUTTON_RIGHT:shut()
   MOUSE_BUTTON_WHEEL_UP:step(-1)
   MOUSE_BUTTON_WHEEL_DOWN:step(1)
   MOUSE_BUTTON_LEFT:
    var index=hit(event.position)
    if index>=0:
     choose(index)
     action("desk" if event.shift_pressed else "resume")
    elif settled and event.position.y>size.y*.84:shut()
 elif event is InputEventMouseMotion and settled:
  var target=hit(event.position)
  if target>=0 and event.relative.length()>.6:choose(target)
 return true

func project(view):
 var items=[]
 edges=[]
 for i in COUNT:
  if !is_live(first+i):
   edges.append(PackedVector2Array())
   items.append([])
   continue
  var sheet=oak.letters[i][0]
  var corners=PackedVector2Array()
  for a in [Vector2(-1.,-1.),Vector2(1.,-1.),Vector2(1.,1.),Vector2(-1.,1.)]:
   corners.append(eye.unproject_position(sheet.to_global(Vector3(a.x*.162,.012,a.y*.106))))
  edges.append(corners)
  # Text is drawn in the shell at the display's native pixel density.
  # Share a baseline in parts per ten thousand, with no identifying data.
  var a=eye.unproject_position(sheet.to_global(Vector3(-.131,.013,-.073)))
  var b=eye.unproject_position(sheet.to_global(Vector3(.131,.013,-.073)))
  var center=(a+b)*.5/view
  items.append([roundi(center.x*10000.),roundi(center.y*10000.),
    roundi(a.distance_to(b)/view.x*10000.),roundi(rad_to_deg((b-a).angle())*10.)])
 needs_page=false
 if !world.desktop:return
 var value=JSON.stringify([first,slot,items])
 if last!=value:
  last=value
  message("place "+value)

func tick(dt,view):
 if waiting:
  if Time.get_ticks_msec()>waiting:waiting=0
  elif !world.locked and !world.covered and world.get_window().has_focus():begin()
 if !visible:return false
 if regain:
  if world.get_window().has_focus():
   regain=false
   transfer_until=0
  elif Time.get_ticks_msec()>transfer_until:
   leave()
   return true
 if size!=view:last=""
 size=view
 time=clampf(time+dt*(-2.24 if closing else 1.98),.0,1.)
 if closing and time<=.0:
  leave()
  return true
 var before=settled
 settled=time>=1. and !closing
 var angle=rad_to_deg(2.*atan(maxf(.537,.834*view.y/view.x)))
 var goal=Transform3D(Basis.from_euler(Vector3(ROTATION,.0,.0)),TARGET)
 var k=smoothstep(.0,.804,time) if nearby else (1. if time>=.217 else .0)
 eye.transform=pivot.interpolate_with(goal,k)
 eye.fov=lerpf(lens,angle,k)
 eye.force_update_transform()
 oak.travel(time)
 var change=before!=settled or needs_page or last==""
 for i in COUNT:
  if !is_live(first+i):continue
  var target=1. if i+first==slot and !closing and time>.68 else .0
  if absf(lift[i]-target)>.0001:
   change=true
   lift[i]=move_toward(lift[i],target,dt*6.74)
   oak.pose(i,smoothstep(.0,1.,lift[i]))
 if settled and active and (change or !world.desktop):project(view)
 queue_redraw()
 return true

func _draw():
 if !nearby and time<.491:
  var f=smoothstep(.0,.174,time)*(1.-smoothstep(.254,.49,time))
  draw_rect(Rect2(Vector2.ZERO,size),Color(DIM,f))
