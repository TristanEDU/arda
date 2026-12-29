extends RefCounted
# The door renderer owns the mechanical clock. Drive only the rendering
# camera from that clock. The saved pose and all survey targets stay exact.
var began=-1
var waiting=0
var age=0
var leaving=false
var travel=0.
var rate=1.
var origin=0.
var room
var fov=68.
var detail=.7
var gain=0.
var distance=0.
var seen=false
var busy=false
var next_draw=0.
var overlay=1.
var lab=false
const END=5.04

func submitted(now):
 waiting=now+940

func start(target,cmd):
 var parts=cmd.split(" ",false)
 if parts.size()!=5 or parts[1] not in ["o","i"] or !parts[2].is_valid_int():return
 if target.locked or target.quitting:return
 if parts[1]=="i" and (seen or target.covered):return
 if !parts[3].is_valid_float() or !parts[4].is_valid_float():return
 if !is_finite(parts[3].to_float()) or !is_finite(parts[4].to_float()):return
 if !is_instance_valid(room):
  room=target
  fov=room.cam.fov
  detail=room.get_viewport().scaling_3d_scale
  gain=AudioServer.get_bus_volume_db(0)
  distance=0.
  var view=room.cam.get_camera_transform()
  for i in range(1,14):
   var p=view.origin+view.basis.z*(i*.045)
   if !room.allowed(p):break
   distance=i*.045
 # Reflect the destination on the far sill and in the recessed moulding.
 # This follows the real view even on a restored balcony or mid-turn.
 print("WESTLANDS_BEYOND ", "valley" if room.cam.position.z< -5.41 and cos(room.yaw)>.21 else "hearth")
 leaving=parts[1]=="o"
 seen=false
 lab=OS.get_environment("WESTLANDS_LAB")=="1" and OS.get_environment("WESTLANDS_ENTRY_PROFILE")=="1"
 waiting=0
 next_draw=0.
 origin=clampf(parts[3].to_float(),0.,END)
 if !leaving and origin<=.001:busy=false
 rate=clampf(parts[4].to_float(),.8,1.9)
 age=clampi(roundi(Time.get_unix_time_from_system()*1000.)-parts[2].to_int(),0,7600)
 began=Time.get_ticks_msec()
 room.wake_frames()
 tick(target)

func reserve():
 # Only the concealed alignment can choose a lighter view. Remember
 # that decision for withdrawal, never change preset mid-swing.
 if began>=0 and !leaving and travel<1.18:busy=true

func stop():
 waiting=0
 if is_instance_valid(room) and is_instance_valid(room.cam):
  room.cam.fov=fov
  if !is_equal_approx(room.get_viewport().scaling_3d_scale,detail):room.apply_scale(detail)
  RenderingServer.camera_set_transform(room.cam.get_camera_rid(),room.cam.get_camera_transform())
  AudioServer.set_bus_volume_db(0,gain)
  room.idle_time=0.
  show_marks(1.)
  if !room.shelved and !room.quitting:room.wake_frames()
 room=null
 began=-1
 leaving=false

func mix(target):
 if began>=0 and (target.locked or target.covered or target.quitting):stop()

func cleared():
 if !leaving:stop()

func show_marks(opacity):
 overlay=opacity
 for mark in [room.hint,room.status,room.cursor]+room.marks:
  if is_instance_valid(mark):mark.modulate.a=opacity

func tick(target):
 if began<0:return
 if target.covered or target.locked or target.quitting:
  stop()
  return
 var now=Time.get_ticks_msec()
 var elapsed=(now-began+age)*.001
 travel=origin+elapsed*rate*(-1. if leaving else 1.)
 if travel>END+.1 or elapsed>7.5:
  stop()
  return
 var u=clampf(travel,0.,END)
 # The first room draws can reveal contention that was absent when
 # only the gate painted. Allow two 60 Hz input ticks of slack. Keep
 # the same budget once a gap is visible.
 if !leaving and u<1.68 and next_draw>0. and now-next_draw>34.:busy=true
 var balcony=room.cam.position.z< -5.41 and cos(room.yaw)>.21
 var temporary=minf(detail,.58 if balcony else .49)
 if busy:temporary=minf(detail,.51 if balcony else .44)
 var desired=temporary if (leaving or u>=1.18) and u<4.85 else detail
 if !is_equal_approx(room.get_viewport().scaling_3d_scale,desired):
  room.apply_scale(desired)
  if busy and desired<detail:RenderingServer.directional_shadow_atlas_set_size(1024,true)
 var step=smoothstep(1.49,END-.08,u)
 var left=1.-step
 var view=room.cam.get_camera_transform()
 # A short dolly limited by the real walking area. Keep the ordinary
 # projection at either handoff, including input that skips the passage.
 view.origin+=view.basis.z*distance*left
 view.origin+=view.basis.x*.025*sin(TAU*step)
 view.origin+=view.basis.y*(.018*left+.013*sin(2.*TAU*step)*sin(PI*step))
 room.cam.fov=fov+9.4*left
 RenderingServer.camera_set_transform(room.cam.get_camera_rid(),view)
 var clear=smoothstep(4.64,5.04,u)
 if leaving:clear=minf(clear,1.-smoothstep(0.,.19,elapsed))
 show_marks(clear)
 AudioServer.set_bus_volume_db(0,gain+linear_to_db(lerpf(.002,1.,smoothstep(1.28,3.97,u))))

func spare_frame(now):
 # Keep the keyboard and audio on the ordinary clock. Only the expensive
 # room draws yield to the moving doors. Resume before the first sliver
 # of sky and give the original resolution a frame before handoff.
 if waiting>now or (began>=0 and travel<1.29):return true
 if began<0 or travel>=4.85:return false
 if now<next_draw:return true
 var valley=room.cam.position.z< -5.41 and cos(room.yaw)>.21
 var fps=(21 if valley else 11) if !room.on_battery else (18 if valley else 10)
 if busy:fps=16 if valley else 8
 var interval=1000./fps
 next_draw=maxf(next_draw,now-interval*.35)+interval
 if lab and travel>=1.59:
  print("WESTLANDS_EYE ",roundi(Time.get_unix_time_from_system()*1000.)," ",roundi(travel*1000.)," ",Engine.get_frames_drawn()," ",roundi(room.cam.fov*1000.)," ",int(busy))
 return false

func pass_on_input(event):
 if leaving or (began<0 and !waiting):return
 if (event is InputEventMouseButton or event is InputEventKey) and event.pressed and !event.is_echo():
  seen=true
  stop()
  print("WESTLANDS_THROUGH")
