extends CanvasLayer
# The telescope looks out of a real opening in the study. Keep the player's
# camera intact, including on loss of focus or a workspace switch.
var eye=Camera3D.new()
var backing=ColorRect.new()
var ring=ShaderMaterial.new()
var labels=[]
var world
var bearing=Vector2.ZERO
var lead=Vector2.ZERO
var start=Vector2.ZERO
var elapsed=.0
var duration=.0
var aperture=23.6
var nominal=23.6
var crop=1.
var busy=false
var centred=-1
var pointed=-1
var waiting=0
var grace=0
var previous=""

# The lens only needs the central square. Leave the parent window at
# its saved quality, share its world, and never draw the room twice.
var glass:SubViewport
var field:TextureRect
var standalone=false
var remembered=false
var careful=true
var focus=.0
var last_size=Vector2.ZERO
var last_output=Vector2i.ZERO

func mount(room):
 standalone=DisplayServer.get_name()!="headless" and "--plain-glass" not in OS.get_cmdline_user_args()
 if !standalone:
  room.add_child(eye)
  return
 glass=SubViewport.new()
 glass.size=Vector2i(2,2)
 glass.gui_disable_input=true
 glass.render_target_update_mode=SubViewport.UPDATE_DISABLED
 room.add_child(glass)
 glass.world_3d=room.get_viewport().world_3d
 glass.add_child(eye)
 field=TextureRect.new()
 field.mouse_filter=Control.MOUSE_FILTER_IGNORE
 field.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 field.texture=glass.get_texture()
 add_child(field)

# Store the full vertical angle with the same precision as Camera3D.
# The lens only has to render the cone visible through the metalwork.
# Its shorter image plane needs the same focal length in display pixels.
func set_angle(angle):
 nominal=Vector2(angle,0.).x
 eye.fov=rad_to_deg(2.*atan(tan(deg_to_rad(nominal)*.5)*crop))

func resize_image(size):
 var pixels=world.get_window().size
 if last_size==size and last_output==pixels:return
 var flags=OS.get_cmdline_user_args()
 # Diameter of the clear aperture in eyepiece.gdshader, with room
 # for feathering, the focus filter, and a fractional display pixel.
 var fit=.887 if size.x<size.y*1.59 else 1.
 var diameter=minf(size.x,size.y)*.796*fit
 var side=ceilf(diameter*.5+5.)*2.
 if "--uncropped" in flags:side=size.y
 field.size=Vector2.ONE*side
 field.position=((size-field.size)*.5).round()
 crop=side/size.y
 set_angle(nominal)
 world.finish.set_shader_parameter("field_ratio",crop)
 var daily=world.get_viewport().scaling_3d_scale
 # On the pinned mobile renderer, multisampling can give the fog pass
 # an all-sky depth buffer. Sample the square more densely instead.
 var native_scale=1.287 if daily>=.6 else .846
 if world.cinema or "--glass-smooth" in flags:native_scale=1.682
 if "--glass-low" in flags:native_scale=1.
 glass.msaa_3d=Viewport.MSAA_DISABLED
 glass.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED if "--glass-crisp" in flags else Viewport.SCREEN_SPACE_AA_FXAA
 # Qt and the scene use logical coordinates. Size the render target
 # from the actual output, including on a fractionally scaled display.
 var bounds=field.size*(Vector2(pixels)/size)
 var cap=2160./maxf(bounds.y,1.)
 glass.size=Vector2i((bounds*minf(cap,native_scale)).round())
 last_output=pixels
 last_size=size
 if world.smoke:print("GLASS RESOLUTION ",glass.size," FXAA ",glass.screen_space_aa)

func fit_lens():
 if !standalone:return
 resize_image(world.get_viewport().get_visible_rect().size)
 remembered=world.get_viewport().disable_3d
 world.get_viewport().disable_3d=true
 # Submit on this first frame. With UPDATE_WHEN_VISIBLE the frame
 # that first samples the texture can contain an empty render target.
 # The lens and both its attachments are retired explicitly on leave.
 glass.render_target_update_mode=SubViewport.UPDATE_ALWAYS

func put_away():
 if !standalone:return
 glass.render_target_update_mode=SubViewport.UPDATE_DISABLED
 world.finish.set_shader_parameter("field_ratio",1.)
 world.get_viewport().disable_3d=remembered
 glass.size=Vector2i(2,2)
 last_size=Vector2.ZERO

func attach(room):
 world=room
 careful=!("--glass-sharp" in OS.get_cmdline_user_args())
 visible=false
 room.add_child(self)
 eye.position=room.beacons.EYE
 eye.environment=room.cam.environment
 eye.near=.15
 set_angle(aperture)
 mount(room)
 backing.mouse_filter=Control.MOUSE_FILTER_IGNORE
 ring.shader=preload("res://eyepiece.gdshader")
 ring.set_shader_parameter("plate",preload("res://celestial.png"))
 backing.material=ring
 add_child(backing)
 for j in 9:
  var text=Label.new()
  text.mouse_filter=Control.MOUSE_FILTER_IGNORE
  text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  text.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
  text.add_theme_font_override("font",preload("res://Cinzel.ttf"))
  text.add_theme_font_size_override("font_size",17)
  text.add_theme_color_override("font_color",Color("ffe1a6" if j in [0,3,5] else "e1ccac"))
  text.add_theme_constant_override("outline_size",3)
  text.add_theme_color_override("font_outline_color",Color("18140f"))
  add_child(text)
  labels.append(text)

func point(i):
 var direction=world.beacons.lights[i]-eye.position
 return Vector2(atan2(direction.z,direction.x),atan2(direction.y,Vector2(direction.x,direction.z).length()))

func trace(state):
 if OS.get_environment("WESTLANDS_LAB")=="1":print("WESTLANDS_LENS ",state)

func request():
 trace("request")
 if world.locked:return
 waiting=Time.get_ticks_msec()+2100

func begin(index=-1):
 waiting=0
 world.stop_flight()
 world.resume()
 world.focus=-1
 world.chosen=-1
 world.idle_time=.0
 world.cursor.hide()
 world.hint.hide()
 world.status.hide()
 for mark in world.marks:mark.hide()
 if index<0:index=world.navigator.here
 if index<0 or index>=world.beacons.lights.size():index=4
 previous=""
 if !visible:fit_lens()
 visible=true
 waiting=0
 grace=Time.get_ticks_msec()+93
 world.finish.set_shader_parameter("magnify",true)
 eye.make_current()
 bearing=point(index)
 lead=bearing
 aperture=23.6
 set_angle(aperture)
 busy=false
 orient()
 focus=focus_power()
 world.finish.set_shader_parameter("dioptre",focus)
 compose(world.get_viewport().get_visible_rect().size)
 if !world.smoke:
  Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
  world.effect(3)

func leave():
 waiting=0
 if !visible:return
 visible=false
 put_away()
 trace("closed")
 busy=false
 world.finish.set_shader_parameter("magnify",false)
 world.cam.make_current()
 world.idle_time=.0
 if !world.smoke:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func pan(delta):
 if delta.length_squared()<.000000001:return
 busy=false
 bearing+=delta
 bearing.x=clampf(bearing.x,-1.02,1.061)
 bearing.y=clampf(bearing.y,-.35,.346)
 orient()

func orient():
 eye.rotation=Vector3(bearing.y,-PI*.5-bearing.x,.0)
 var best=INF
 for i in world.beacons.lights.size():
  var dist=bearing.distance_to(point(i))
  if dist<best:
   pointed=i
   best=dist
 centred=pointed if !busy and best<minf(.058,deg_to_rad(nominal)*.157) else -1

func turn(step):
 var idx=pointed
 if busy:
  for j in world.beacons.lights.size():
   if point(j).is_equal_approx(lead):idx=j
 start=bearing
 lead=point(posmod(idx+step,world.beacons.lights.size()))
 elapsed=.0
 duration=.191+minf(.52,lead.distance_to(start)*.47)
 busy=true
 orient()
 world.effect(3)

func zoom(amount):
 var next=clampf(aperture*pow(1.273,amount),8.6,44.)
 if next!=aperture:world.effect(1)
 aperture=next

func travel():
 if centred<0:return
 var destination=centred
 leave()
 if world.desktop and destination!=world.navigator.here:world.open_leaf("settlement-"+str(destination+1))

func respond(event):
 if event is InputEventKey and event.pressed and !event.echo:
  match event.keycode:
   KEY_ESCAPE,KEY_T:leave()
   KEY_TAB,KEY_BACKTAB:turn(-1 if event.shift_pressed or event.keycode==KEY_BACKTAB else 1)
   KEY_EQUAL,KEY_PLUS,KEY_KP_ADD:zoom(-1)
   KEY_MINUS,KEY_KP_SUBTRACT:zoom(1)
   KEY_ENTER,KEY_KP_ENTER,KEY_E:travel()
   KEY_M:world.toggle_audio()
   KEY_W,KEY_A,KEY_S,KEY_D,KEY_SLASH,KEY_J,KEY_HOME,KEY_R,KEY_BACKSPACE,KEY_0,KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9:
    leave()
    return false
 if event is InputEventMouseButton and event.pressed:
  match event.button_index:
   MOUSE_BUTTON_WHEEL_UP:zoom(-1)
   MOUSE_BUTTON_WHEEL_DOWN:zoom(1)
   MOUSE_BUTTON_RIGHT:leave()
   MOUSE_BUTTON_LEFT:travel()
 if event is InputEventMouseMotion and Time.get_ticks_msec()>=grace:
  pan(event.screen_relative*Vector2(1.,-1.)*(.000024*nominal))
 return true

func focus_power():
 if !careful:return -1.
 if pointed<0:return .0
 var target=world.beacons.lights[pointed]
 var dist=bearing.distance_to(point(pointed))
 var distance=eye.position.distance_to(target)
 var cone=deg_to_rad(nominal)
 return (1.-smoothstep(.137*cone,.438*cone,dist))/maxf(distance,1.)

func tick(delta,size):
 if waiting:
  if Time.get_ticks_msec()>waiting:
   trace("timeout")
   waiting=0
  elif !world.locked and !world.covered and world.get_window().has_focus():begin()
 if !visible:return false
 if standalone:resize_image(size)
 if busy:
  elapsed+=delta
  var t=smoothstep(.0,duration,elapsed)
  bearing=start.lerp(lead,t)
  if elapsed>=duration:busy=false
  orient()
 if !world.smoke:
  var change=Vector2(world.key(KEY_RIGHT)-world.key(KEY_LEFT),world.key(KEY_UP)-world.key(KEY_DOWN))
  pan(change*minf(.067,delta)*deg_to_rad(nominal)*.832)
 if !is_equal_approx(aperture,nominal):
  set_angle(lerpf(nominal,aperture,minf(1.,delta*14.)))
  orient()
 var sharp=focus_power()
 if !is_equal_approx(sharp,focus):
  focus=lerpf(focus,sharp,minf(1.,delta*10.))
  world.finish.set_shader_parameter("dioptre",focus)
 compose(size)
 return true

func centred_text(i,value,p):
 var text=labels[i]
 text.text=value
 text.reset_size()
 text.position=(p-.5*text.size).round()
 text.show()

func compose(size):
 var small=size.x<size.y*1.59
 var mid=size*.5
 var side=minf(size.x,size.y)
 var nav=world.navigator
 var here=centred>=0 and centred==nav.here
 var watched=centred>=0 and nav.urgent(centred)
 var known=centred>=0 and nav.houses[centred]>=0
 var name=nav.NAMES[centred] if centred>=0 else "Eastern watch"
 var count=nav.houses[centred] if known else -1
 var light=""
 if watched:light="Agent needs attention"
 elif known:light=str(count)+(" window" if count==1 else " windows")
 var where=("Here" if here else "Travel") if centred>=0 else "Pan to a lamp"
 var mag="%.1f×"%(tan(deg_to_rad(world.cam.fov)*.5)/tan(deg_to_rad(nominal)*.5))
 var muted="    Muted" if world.mute else ""
 var note=str([size,name,mag,small,where,light,muted])
 ring.set_shader_parameter("bearing",bearing.x)
 ring.set_shader_parameter("power",clampf(log(44./nominal)/log(44./8.6),.0,1.))
 if note==previous:return
 previous=note
 trace(centred+1)
 backing.size=size
 ring.set_shader_parameter("lit",centred>=0)
 for label in labels:label.hide()
 var k=clampf(side/910.,.816,1.82)
 for j in labels.size():
  labels[j].add_theme_font_size_override("font_size",roundi(k*[27,17,16,17,16,29,16,16,17][j]))
 var action="Click or E   ·   Travel" if centred>=0 and !here else ("Click or E   ·   Return" if here else "Aim at a lantern")
 if small:
  var info=name+("    ·    "+where if here else "")+("    ·    "+light if light else "")
  centred_text(0,info,mid-Vector2(.0,.446)*side)
  centred_text(1,action+"     /     Esc   ·   Return",mid+Vector2(.0,.421)*side)
  centred_text(2,"Tab   Towers    /    Arrows   Pan    /    +  –   Zoom    "+mag+muted,mid+Vector2(.0,.463)*side)
  return
 var left=mid-Vector2(.622,-.029)*side
 var right=mid+Vector2(.622,.017)*side
 centred_text(0,name,left-Vector2(.0,.018)*side)
 centred_text(2,("Here     ·     " if here else "")+"The East Road",left-Vector2(.0,.071)*side)
 if light:centred_text(1,light,left+Vector2(.0,.026)*side)
 centred_text(3,action,left+Vector2(.0,.087)*side)
 centred_text(4,"Tab   ·   Next light",left+Vector2(.0,.121)*side)
 centred_text(5,mag,right-Vector2(.0,.036)*side)
 centred_text(6,"Wheel or + / –   ·   Zoom",right+Vector2(.0,.009)*side)
 centred_text(7,"Mouse or arrows   ·   Pan",right+Vector2(.0,.045)*side)
 centred_text(8,"Esc   ·   Return"+muted,right+Vector2(.0,.108)*side)
