extends RefCounted
# A swing arm on the bookcase. Keep the pilot alight so the lamp is
# findable after dark. Only an acknowledged change at the compositor
# can open the wick. The setting lives with the shell, never in this room.
const SOURCE=Vector3(-2.937,1.432,3.021)
const DIM=.232
const LIT=.602
var pivot=-1
var glass
var light
var opened=false
var visit=0
var reach=Rect2()
var frame=Vector2.ZERO
var pressed=false
var wick=.0
var ratio=.0

func present(r):
 visit+=1
 pressed=false
 frame=r.get_viewport().get_visible_rect().size
 var centre=r.cam.unproject_position(SOURCE)
 var rise=centre.distance_to(r.cam.unproject_position(SOURCE+Vector3.UP*.216))
 var k=minf(frame.x/1672.,frame.y/941.)
 var tall=clampf(2.1*rise,47.*k,322.*k)
 var span=Vector2(maxf(42.*k,tall*.67),tall)
 reach=Rect2(centre-span*.5,span)
 print("WESTLANDS_OPEN lamplight ",roundi(10000.*centre.x/frame.x)," ",roundi(10000.*centre.y/frame.y)," ",roundi(10000.*rise/frame.y)," ",visit)

# A still pointer can remain with the room until it moves. Offer one
# physical turn on release, only on the same glass that opened the control.
func touch(r,event):
 if !visit or !event is InputEventMouseButton or event.button_index!=MOUSE_BUTTON_LEFT:return
 var hit=r.veiled and !r.locked and frame==r.get_viewport().get_visible_rect().size and reach.has_point(event.position)
 var complete=hit and pressed and !event.pressed
 pressed=hit and event.pressed
 if complete:
  reach=Rect2()
  print("WESTLANDS_TURN_WICK ",visit)

func install(book):
 var r=book.r
 var oak=preload("res://carven.gd")
 if !oak.new().build(r,"res://lantern.oak"):
  push_error("Missing lamp arm")
  return
 glass=ShaderMaterial.new()
 glass.shader=preload("res://mica.gdshader")
 glass.set_shader_parameter("leaf",preload("res://brown_leather.jpg"))
 if !oak.new().build(r,"res://mica.oak",glass):
  push_error("Missing lamp panes")
  return
 light=r.light(SOURCE,"ffcb88",2.14,DIM)
 pivot=book.add(SOURCE,"Reading light   ·   Warm paper across displays","lamplight",.197)

func change(enabled):
 opened=enabled

func update(dt,t,still=false):
 if !light:return
 var target=1. if opened else .0
 wick=target if still else move_toward(wick,target,dt*3.41)
 var flicker=1.+.024*sin(t*7.64)+.01*sin(t*15.7)
 var aperture=wick*wick*(3.-2.*wick)
 light.light_energy=lerpf(DIM,LIT,aperture)*flicker
 glass.set_shader_parameter("flicker",flicker)
 if ratio!=aperture:
  ratio=aperture
  glass.set_shader_parameter("open",aperture)
