extends Node3D
var cam=Camera3D.new()
var satchel=preload("res://satchel.gd").new()
var cedar=preload("res://secretaire.gd").new()
var drawer=preload("res://drawer.gd").new()
var sunlight
var tower_lights
var shelves_light=[]
var finish=ShaderMaterial.new()
var horizon
var water=ShaderMaterial.new()
var clouds=ShaderMaterial.new()
var gem
var lookout=preload("res://lookout.gd").new()
var silver=preload("res://silver.gd").new()
var letter
var clock_mode=0
var clock_min=-1
var music_elsewhere=false
var world_gain=.78
var duck_music=true
var background_audio=false
var master_slider
var hour_button
var duck_button
var ambient_button
var media_gain=1.
var materials={}
var meshes={}
var mould=preload("res://stonework.gd").new()
var lamps=[]
var flames=[]
var barriers=[]
var travel=preload("res://travel.gd").new()
var velocity=Vector3.ZERO
var targets=[]
var t=0.
var yaw=0.
const ENTRANCE=preload("res://travel.gd").ENTRANCE
var tilt=ENTRANCE[2]
var focus=-1
var chosen=-1
var marks=[]
var walking=false
# Hyprland may omit an absolute motion if unlocking leaves the pointer
# exactly at the hint. Godot 4.4 otherwise retains its pre-lock position.
var just_aimed=false
var aim_on_unlock=false
var menu=false
var cursor=Label.new()
var hint=preload("res://inscription.gd").new()
var status=Label.new()
var panel=PanelContainer.new()
var config=ConfigFile.new()
var sounds=[]
var arda=preload("res://arda.gd").new()
var score=preload("res://music.gd").new()
var listening=preload("res://audition.gd").new()
var mute=false
var levels=[.33,.42,.14,.23,.25]
var level_sliders=[]
var on_battery=false
var locked=false
var last_change=0
var dirty=false
# Leave a recoverable pose after free movement, even if there is never
# a clean focus change. A long walk should not write once per step.
var noted=Transform3D.IDENTITY
var pause_at=0
var due_at=0
var air=preload("res://air.gd").new()
var lectern=preload("res://reading.gd").new()
var return_stand=""
var return_until=0
var botany=preload("res://botany.gd").new()
var beacons=preload("res://beacons.gd").new()
var spy=preload("res://spyglass.gd").new()
var shelves=preload("res://armarium.gd").new()
var bindery=preload("res://bindery.gd").new()
var station=preload("res://observatory.gd").new()
var navigator=preload("res://objects.gd").new()
var radii=[.28,.36,.39,1.,1.1,1.19,1.,.16]
var aid=true
var start=ENTRANCE[0]
var cinema=OS.get_cmdline_user_args().has("--ultra") or OS.get_cmdline_user_args().has("--high-mesh")
var smoke=OS.get_cmdline_user_args().has("--test")
var flight:Tween
var covered=false
var veiled=false
var held=false
var allow_hold_after=0
var stand_ready=0
var redraw_at=0
var desk_refresh=0
var parked=false
func park_render(value):
 if value==parked:return
 parked=value
 # The rendering device can submit work for pending resources even when
 # presentation is off. Also disable this viewport until the next refresh.
 RenderingServer.viewport_set_update_mode(get_viewport().get_viewport_rid(),RenderingServer.VIEWPORT_UPDATE_DISABLED if value else RenderingServer.VIEWPORT_UPDATE_ALWAYS)
 RenderingServer.render_loop_enabled=!value
func wake_frames():
 firelight.clear()
 park_render(false)
 allow_hold_after=Time.get_ticks_msec()+640
 stand_ready=Engine.get_frames_drawn()+2
 redraw_at=allow_hold_after+30000
 desk_refresh=allow_hold_after+(5100 if on_battery else 2200)
var desktop=OS.get_cmdline_user_args().has("--desktop") and !smoke
var control=OS.get_environment("WESTLANDS_CONTROL")
var next_poll=0
var idle_time=0.
var bench=false
var moving=false

func mat(c,texture="",energy=0.,metal=0.):
 var k=str([c,texture,energy,metal])
 if materials.has(k):return materials[k]
 var m=StandardMaterial3D.new()
 m.albedo_color=Color(c)
 m.metallic=metal
 m.roughness=.42 if metal else .86
 if texture:
  m.albedo_texture=load("res://"+texture+".jpg")
  m.uv1_triplanar=true
  m.uv1_world_triplanar=true
  m.uv1_scale=Vector3.ONE*(.35 if texture=="herringbone_parquet" else .49)
  m.normal_enabled=true
  m.normal_texture=load("res://"+texture+"_normal.jpg")
  m.normal_scale=.42
 if energy:
  m.emission_enabled=true
  m.emission=Color(c)
  m.emission_energy_multiplier=energy
 materials[k]=m
 return m

func worked(c,age,tint=false):
 var m=ShaderMaterial.new()
 m.shader=preload("res://copper.gdshader")
 m.set_shader_parameter("copper",Color(c))
 m.set_shader_parameter("tooth",preload("res://medieval_blocks_03.jpg"))
 m.set_shader_parameter("hammered",preload("res://brown_leather_normal.jpg"))
 m.set_shader_parameter("tint_edges",tint)
 m.set_shader_parameter("age",age)
 return m

func put(m,p,s,kind="box"):
 # Spend radial detail where the outline can fill the frame. A straight beam
 # needs just its top and bottom profile even when viewed from the side.
 var width=maxf(s.x,s.z)
 if kind=="rod" and width>.09 and p.z> -9.:kind="turned"
 if kind=="orb" and width>.108 and p.z> -9.:kind="bead"
 var ob=MeshInstance3D.new()
 if !meshes.has(kind):
  var mesh
  match kind:
   "box":mesh=BoxMesh.new()
   "orb","bead":
    mesh=SphereMesh.new()
    mesh.radial_segments=26 if kind=="bead" else 11
    mesh.rings=12 if kind=="bead" else 4
   "rod","turned":
    mesh=CylinderMesh.new()
    mesh.radial_segments=32 if kind=="turned" else 10
    mesh.rings=0
    mesh.height=1
   "ring":
    mesh=TorusMesh.new()
    mesh.inner_radius=.965
    mesh.outer_radius=1.035
    mesh.rings=48
    mesh.ring_segments=6
  meshes[kind]=mesh
 ob.mesh=meshes[kind]
 ob.material_override=m
 ob.position=p
 ob.scale=s
 add_child(ob)
 return ob

func beam(m,a,b,r):
 var n=put(m,(a+b)*.5,Vector3(r,a.distance_to(b),r),"rod")
 n.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
 return n

func glow(p,col,r):
 var sp=Sprite3D.new()
 var g=GradientTexture2D.new()
 g.fill=GradientTexture2D.FILL_RADIAL
 g.fill_from=Vector2(.5,.5)
 g.fill_to=Vector2(1,.5)
 g.gradient=Gradient.new()
 g.gradient.offsets=PackedFloat32Array([0,.24,1])
 g.gradient.colors=PackedColorArray([Color(col,.32),Color(col,.088),Color(col,0)])
 sp.texture=g
 sp.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 sp.pixel_size=r/91
 sp.position=p
 add_child(sp)

func light(p,c,r,e):
 var l=OmniLight3D.new()
 l.position=p
 l.light_color=Color(c)
 l.omni_range=r
 l.light_energy=e
 add_child(l)
 lamps.append([l,e])
 return l

var oak
var dark
var gold
var rock
var brass
var lindens=false
var lantern_glass=ShaderMaterial.new()
var detail_lens=preload("res://farsight.gd").new()
var courier=preload("res://kingfisher.gd").new()
var papers=preload("res://stationery.gd").new()
var firelight=preload("res://firelight.gd").new()
var blaze=preload("res://hearth.gd").new()
func candle(p,h=.23):
 blaze.candle(p,h)

func block(x,z,w,d):
 barriers.append(Rect2(x-w*.5-.27,z-d*.5-.27,w+.54,d+.54))

# A theme can be changed while the CPU is still building the room.
# No partially constructed view or settings may replace a saved one.
func cancel_build():
 if !desktop or control.is_empty() or !FileAccess.file_exists(control+".cancel"):return false
 quitting=true
 set_process(false)
 set_process_input(false)
 # Some instruments construct their camera or lamp before their mounting
 # point exists. The tree will release mounted objects and their children.
 for part in [cam,cursor,status,panel,hint.wash,listening.player,air.step,air.trail,
              cedar.body,cedar.runners,cedar.ring,cedar.lamp,
              drawer.eye,drawer.player,drawer.rustle,spy.eye,spy.backing,lookout.eye,
              courier.root,courier.spine,courier.rustle,courier.penumbra,navigator.hours.clicker]:
  if is_instance_valid(part) and !part.get_parent():part.free()
 finish_drawing()
 print("WESTLANDS_CANCELLED")
 get_tree().quit()
 return true

func _ready():
 if cancel_build():return
 seed(123)
 get_tree().auto_accept_quit=false
 Engine.max_fps=60
 oak=mat("b17854","wood_table_001")
 dark=mat("502e25","wood_table_001")
 gold=worked("f1bf7e",.29)
 brass=worked("b28451",.91)
 rock=mat("ada293","medieval_blocks_03")
 blaze.prepare(self)
 papers.begin(self)
 add_child(cam)
 cam.fov=68
 cam.near=.035
 cam.position=start
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("a7cbe6")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("cad7e0")
 env.ambient_light_energy=.47
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 env.adjustment_enabled=true
 env.adjustment_saturation=.87
 env.adjustment_contrast=1.04
 env.glow_enabled=true
 env.glow_intensity=.38
 env.glow_hdr_threshold=1.12
 # The private gallery can compare light assignment using the same
 # geometry, camera, shadows and post-processing on both renderers.
 var cluster_only=smoke and "--gallery" in OS.get_cmdline_user_args() and "--clustered" in OS.get_cmdline_user_args()
 if RenderingServer.get_current_rendering_method()=="forward_plus" and !cluster_only:
  env.ssao_enabled=true
  env.ssao_radius=.92
  env.ssao_intensity=2.85
  env.ssil_enabled=true
  env.ssil_intensity=.56
  env.volumetric_fog_enabled=true
  env.volumetric_fog_density=.018
  env.volumetric_fog_length=16
  env.volumetric_fog_ambient_inject=.24
  env.volumetric_fog_sky_affect=0.
  get_viewport().use_taa=true
 var room_light=WorldEnvironment.new()
 room_light.environment=env
 add_child(room_light)
 cam.environment=env
 finish.shader=preload("res://contact.gdshader")
 if !"--plain" in OS.get_cmdline_user_args():
  var plate=MeshInstance3D.new()
  plate.mesh=QuadMesh.new()
  plate.mesh.size=Vector2(2,2)
  plate.extra_cull_margin=512
  plate.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  preload("res://irradiance.gd").mount(finish)
  plate.material_override=finish
  finish.render_priority=-120
  if RenderingServer.get_current_rendering_method()=="forward_plus" and !cluster_only:finish.set_shader_parameter("strength",.0)
  # All three eyes share one World3D. The vertex shader writes clip
  # coordinates, and the large cull margin keeps this one screen pass
  # in view even when the main camera is parked behind the reader.
  cam.add_child(plate)
  plate.layers=4
  plate.position.z=-.6
 var sun=DirectionalLight3D.new()
 sunlight=sun
 sun.rotation_degrees=Vector3(-34,161,0)
 sun.light_color=Color("fff1c7")
 sun.light_energy=1.12
 sun.shadow_enabled=true
 sun.light_volumetric_fog_energy=3.6
 sun.directional_shadow_max_distance=20
 if not cinema:
  sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
  sun.directional_shadow_split_1=.295
 add_child(sun)
 var sky=Sky.new()
 horizon=ShaderMaterial.new()
 horizon.shader=preload("res://valley.gdshader")
 horizon.set_shader_parameter("landscape",load("res://high-pass.png"))
 water.shader=preload("res://falls.gdshader")
 clouds.shader=water.shader
 clouds.set_shader_parameter("clouds",true)
 sky.sky_material=horizon
 env.sky=sky
 env.background_mode=Environment.BG_SKY
 env.fog_enabled=true
 env.fog_density=.00062
 env.fog_light_color=Color("9aabb0")
 env.fog_light_energy=.81
 env.fog_sky_affect=.07
 # The old wooden deck at y=0 cut through the bevels of two courses of stone.
 if cancel_build():return
 put(rock,Vector3(0,-.146,0),Vector3(12,.216,12))
 put(dark,Vector3(0,7.342,0),Vector3(12,.21,12))
 put(rock,Vector3(0,3,5.6),Vector3(12,6,.2))

 var framed=preload("res://carven.gd").new().build(self,"res://press.oak")
 if !framed:push_warning("Using the simple shelf frame")
 lindens=preload("res://carven.gd").new().build(self,"res://lindens.oak")
 if !lindens:push_warning("Using the square library posts")
 for side in [-1,1]:
  if side<0:put(rock,Vector3(side*5.52,3,0),Vector3(.25,6,11.3))
  put(rock,Vector3(side*4.74,3,-5.57),Vector3(1.6,6,.25))
  for z in [-3.95,-1.36,1.23,3.82]:
   if side==1 and z>3.:continue
   if side==1 or abs(z)>2:preload("res://library.gd").new().casework(self,side*5.3,z,5 if side==1 and z>0. else 9,framed)
  for z in [-5.3,-2.65,0,2.65,5.3]:
   if side>0 and z>=0:
    if !lindens and z<4.:put(oak,Vector3(side*4.62,1.487,z),Vector3(.31,2.974,.32))
    continue
   if !lindens or z==0:
    put(oak,Vector3(side*4.62,1.866,z),Vector3(.31,3.732,.32))
    for y in [.22,3.333,3.371]:
     put(brass,Vector3(side*4.62,y,z),Vector3(.37,.08,.39))
   if abs(z)>1:
    var p=Vector3(side*4.23,2.14,z)
    if !lindens:
     beam(brass,p-Vector3.UP*.014,p+Vector3(side*.39,-.388,0),.046)
     put(brass,p+Vector3(side*.236,-.307,0),Vector3(.079,.314,.129))
     beam(brass,p+Vector3(side*.244,-.225,0),p,.029)
    candle(p)
    light(p+Vector3.UP*.4,"ffb766",3.35,1.56)
 if cancel_build():return
 preload("res://arcade.gd").new().build(self)
 light(Vector3(0,3.84,-4.62),"bed4f6",7,1.44)
 botany.begin(self)
 furnish()
 if quitting or cancel_build():return
 shelves.build(self)
 botany.finish()
 if cancel_build():return
 preload("res://roofscape.gd").new().paint(self)
 preload("res://tracery.gd").new().fit(self)
 if cancel_build():return
 preload("res://vault.gd").new().fit(self)
 station.build(self)
 preload("res://gallery.gd").new().build(self)
 bindery.finish(self)
 papers.finish()
 navigator.build(self)
 cedar.mount(self)
 lookout.install(self)
 air.build(self)
 if cancel_build():return
 batch_boxes()
 if RenderingServer.get_current_rendering_method()=="mobile" and !"--bake" in OS.get_cmdline_user_args():
  Lighting.new().install(self)
 blaze.shadows()
 travel.prepare(barriers)
 setup_ui()
 spy.attach(self)
 drawer.install(self,cedar)
 if smoke and OS.get_cmdline_user_args().has("--bake"):
  set_process(false)
  return
 if smoke and OS.get_cmdline_user_args().has("--objects"):
  set_process(false)
  get_tree().quit(0 if navigator.verify() and preload("res://views.gd").new().lanes(self) else 1)
  return
 if smoke and OS.get_cmdline_user_args().has("--routes"):
  set_process(false)
  get_tree().quit(0 if travel.verify() and preload("res://sightlines.gd").new().verify(self) else 1)
  return
 if cancel_build():return
 restore()
 if desktop:
  # In Godot 4.4 the Wayland vsync emulator waits up to a second for a
  # callback. Covered layers can legitimately stop receiving those callbacks.
  # Keep the same presentation mode and pace the renderer ourselves.
  DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_MAILBOX)
  OS.unset_environment("WAYLAND_SOCKET")
  OS.unset_environment("WESTLANDS_CONTROL")
  Engine.max_fps=20
  if OS.get_cmdline_user_args().has("--entrance"):
   RenderingServer.frame_pre_draw.connect(mark_scene,CONNECT_ONE_SHOT)
  RenderingServer.frame_post_draw.connect(announce,CONNECT_ONE_SHOT)
 if smoke and OS.get_cmdline_user_args().has("--silver"):
  var result=await silver.capture(self,OS.get_environment("STUDY_OUT"))
  get_tree().quit(result)
  return
 if smoke and OS.get_cmdline_user_args().has("--gallery"):
  await preload("res://views.gd").new().capture(self)
  return
 if OS.get_cmdline_user_args().has("--exercise"):
  exercise()
  return
 if smoke and OS.get_cmdline_user_args().has("--audio-check"):
  set_process(false)
  if AudioServer.get_driver_name()!="Dummy":
   get_tree().quit(4)
   return
  var bus=AudioServer.get_bus_volume_db(0)
  # A stopped stream cannot enter the paused state. Start the test
  # voices only on the dummy driver to exercise their real lifecycle.
  for channel in air.stream:channel.play()
  mix_audio(true)
  var cues=effect(0)==null and effect(2)==null and effect(3)==sounds[3] and effect(1)==sounds[1] and effect(4)==sounds[4]
  print("Gesture channel ownership ",cues)
  cues=cues and await listening.verify(self)
  var ambient=sounds[0].volume_db
  var interaction=sounds[1].volume_db
  var music=sounds[2].volume_db
  handle_command("playing")
  update_media_gain(1.)
  mix_audio(true)
  var ok=cues and sounds[2].volume_db<music-20 and sounds[0].volume_db==ambient and sounds[1].volume_db==interaction
  ok=ok and air.soft.size()==6 and air.boots.size()==5
  var proof=true
  var last_shoe=null
  var sample=null
  for place in [[Vector3(0.,1.63,1.19),true],[start,true],
   [Vector3(-2.51,1.18,.3),true],[Vector3(-2.61,1.18,.3),false],
   [Vector3(2.41,1.68,.3),true],[Vector3(2.587,1.68,.3),false],
   [Vector3(0.,1.68,-3.68),true],[Vector3(0.,1.68,-3.87),false],
   [Vector3(0.,1.68,4.36),true],[Vector3(0.,1.68,4.61),false],
   [Vector3(0.,1.68,-7.22),false],[Vector3(2.297,1.91,3.12),false],
   [Vector3(.48,4.91,.11),false]]:
   for k in range(3):
    var shoe=air.plant(place[0])
    proof=proof and shoe!=last_shoe and shoe.stream!=null and shoe.stream!=sample
    proof=proof and (shoe.stream in air.soft)==place[1] and (shoe.stream in air.boots)!=place[1]
    last_shoe=shoe
    sample=shoe.stream
  print("Floor footsteps passed ",proof)
  ok=ok and proof
  background_audio=true
  mix_audio(false)
  ok=ok and air.step.volume_db< -90 and air.trail.volume_db< -90
  ok=ok and sounds[0].volume_db==ambient and sounds[1].volume_db < -90 and sounds[2].volume_db < -90
  toggle_audio()
  mix_audio(true)
  for track in sounds+[courier.rustle]:ok=ok and track.stream!=null and track.volume_db < -90
  ok=ok and air.step.volume_db< -90 and air.trail.volume_db< -90
  toggle_audio()
  for i in levels.size():
   handle_command("gain %d 0"%(i+1))
   mix_audio(true)
   for j in levels.size():ok=ok and (sounds[j].volume_db < -90)==(j==i)
   ok=ok and (courier.rustle.volume_db < -90)==(i==4)
   for player in [air.step,air.trail]:ok=ok and (player.volume_db< -90)==(i==3)
   for player in [drawer.player,drawer.rustle,navigator.hours.clicker]:ok=ok and (player.volume_db< -90)==(i==1)
   handle_command("gain %d 35"%(i+1))
  handle_command("hibernate")
  ok=ok and courier.rustle.volume_db< -90
  ok=ok and drawer.player.volume_db< -90 and drawer.rustle.volume_db< -90 and navigator.hours.clicker.volume_db< -90
  ok=ok and air.step.volume_db< -90 and air.trail.volume_db< -90
  for track in sounds:ok=ok and track.volume_db < -90
  handle_command("awaken")
  handle_command("gain 0 0")
  mix_audio(true)
  for track in sounds:ok=ok and track.volume_db < -90
  for player in air.stream+[air.step,air.trail]:ok=ok and player.volume_db < -90
  handle_command("weather")
  handle_command("weather")
  handle_command("weather")
  ok=ok and air.storm>.9 and air.drops.visible
  handle_command("gain 0 70")
  mix_audio(true)
  ok=ok and air.stream[0].volume_db> -90 and air.stream[1].volume_db> -90
  ok=ok and air.stream[2].volume_db< -90
  print("Rain mix and light ",ok," ",[sunlight.light_energy,sunlight.shadow_opacity,air.storm])
  ok=ok and air.stream.size()==5
  ok=ok and air.stream[3].volume_db> -90 and air.stream[4].volume_db> -90
  ok=ok and sunlight.light_energy==.0 and sunlight.shadow_opacity==.0
  ok=ok and air.pavers.get_shader_parameter("storm")>.99
  ok=ok and air.coping.get_shader_parameter("drops")>.99
  ok=ok and air.river.get_shader_parameter("swollen")>.99
  ok=ok and air.torrents.get_shader_parameter("overcast")>.99
  ok=ok and finish.get_shader_parameter("direct_light")==.0
  print("All surface tests in rain ",ok)
  air.mode=1
  air.choose(1.,0.)
  mix_audio(true)
  ok=ok and air.stream[2].volume_db> -90
  for i in [1,3,4]:ok=ok and air.stream[i].volume_db< -90 and air.stream[i].stream_paused
  ok=ok and !air.drops.visible and sunlight.light_energy>.99 and sunlight.shadow_opacity==1.
  ok=ok and air.pavers.get_shader_parameter("storm")==.0
  ok=ok and air.coping.get_shader_parameter("drops")==.0
  ok=ok and air.river.get_shader_parameter("swollen")==.0
  ok=ok and air.torrents.get_shader_parameter("overcast")==.0
  print("Dry stone and paused rain ",ok)
  air.choose(0.,0.)
  mix_audio(true)
  ok=ok and air.stream[2].volume_db< -90
  handle_command("gain 1 0")
  mix_audio(true)
  for player in air.stream:ok=ok and player.volume_db< -90
  air.stop()
  var success=await score.verify(get_tree())
  ok=ok and success and bus==AudioServer.get_bus_volume_db(0)
  print("World mix passed ",ok)
  get_tree().quit(0 if ok else 1)
  return
 if smoke:
  if OS.get_cmdline_user_args().has("--tour"):
   survey(4-1)
  if OS.get_cmdline_user_args().has("--rear"):
   yaw=PI
   cam.position=Vector3(0,1.66,.98)
  if OS.get_cmdline_user_args().has("--desk"):survey(0)
  await get_tree().create_timer(4.4).timeout
  print("FPS ",Engine.get_frames_per_second()," draws ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
  for node in get_children():
   if node is Control:node.hide()
  set_process(false)
  await RenderingServer.frame_post_draw
  var frame="preview"
  for f in ["rear","desk","tour","ultra","night"]:
   if OS.get_cmdline_user_args().has("--"+f):frame=f
  get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../"+frame+".png"))
  set_process(true)
  if OS.get_cmdline_user_args().has("--tour"):
   for i in [1,2,0]:
    survey(i)
    await flight.finished
    print("View ",i," ",cam.position," valid ",allowed(cam.position))
   menu=true
   panel.show()
   await get_tree().create_timer(.35).timeout
   get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../menu.png"))
  get_tree().quit()

func furnish():
 var red=mat("8d694b","quatrefoil_jacquard_fabric",.012)
 var blue=mat("15333a")
 # Fireplace
 block(-4.36,0,1.6,3.82)
 put(rock,Vector3(-5.1,3,0),Vector3(1,6,3.94))
 put(dark,Vector3(-4.56,1,0),Vector3(.18,1.9,2.45))
 put(mat("37302d","mossy_rock"),Vector3(-4.39,.13,0),Vector3(1.12,.26,3.78))
 put(oak,Vector3(-4.46,2.1,0),Vector3(1.24,.23,4))
 put(brass,Vector3(-3.83,2.1,0),Vector3(.02,.06,4))
 blaze.stack()
 var hearth=light(Vector3(-3.764,.934,.08),"ff9c49",3.61,2.29)
 blaze.lamp=hearth
 hearth.shadow_enabled=true
 if "--dual" in OS.get_cmdline_user_args():hearth.omni_shadow_mode=OmniLight3D.SHADOW_DUAL_PARABOLOID
 hearth.shadow_bias=.044
 hearth.shadow_normal_bias=1.52
 for z in [-1.68,-1.44,1.38,1.64]:candle(Vector3(-4,2.23,z),randf_range(.19,.47))
 # Writing desk
 block(0,-.6,3.72,1.34)
 preload("res://kneehole.gd").install(self)
 preload("res://walnut.gd").new().build(self)
 for i in [-1,1]:
  var p=Vector3(i*1.6,1.05,-1)
  candle(p,.58)
  candle(p+Vector3(-i*.2,0,-.06),.34)
  candle(p+Vector3(.02,0,.19),.22)
  light(p+Vector3.UP*.62,"ffbe74",2.3,1.32)
 preload("res://scriptorium.gd").new().mount(self)
 gem=ShaderMaterial.new()
 gem.shader=preload("res://stone.gdshader")
 gem.set_shader_parameter("sky_map",preload("res://high-pass.png"))
 gem.set_shader_parameter("inclusions",preload("res://mossy_rock.jpg"))
 var crystal=silver.MID
 var ball=put(gem,crystal,Vector3.ONE*.42,"orb")
 ball.layers=2
 ball.mesh=ball.mesh.duplicate()
 ball.mesh.radial_segments=64
 ball.mesh.rings=40
 var args=OS.get_cmdline_user_args()
 var shiny=!"--no-reflections" in args
 var room_light=!cinema and !"--direct-probe" in args
 var captured=shiny and !"--bake" in args and silver.light(horizon,gem,room_light) and room_light
 if shiny and !captured:
  var probe=ReflectionProbe.new()
  probe.cull_mask=1|Lighting.MASK
  probe.position=crystal
  probe.size=Vector3(12,8.8,13)
  probe.max_distance=13.
  probe.box_projection=true
  probe.intensity=.97
  probe.ambient_mode=ReflectionProbe.AMBIENT_DISABLED
  probe.update_mode=ReflectionProbe.UPDATE_ONCE
  add_child(probe)
 var sun=Vector3(.989,1.55,-.562)
 var mail=Vector3(-.628,1.072,-.156)
 var base=OS.get_environment("HOME")+"/.config/omarchy/themes/lord-of-the-rings/"
 targets=[
  [crystal,"Seeing stone   ·   Agents",["omarchy-shell","shell","toggle","omarchy.agents"]],
  [Vector3(0,1.15,-.34),"Open chronicle   ·   Files",["omarchy-launch-files"]],
  [sun,"Armillary   ·   Browser",["omarchy-launch-browser"]],
  [Vector3(-4,1,0),"Hearth   ·   Terminal",["xdg-terminal-exec"]],
  [Vector3(4.85,1.908,-1.36),"Archives   ·   Home",["omarchy-launch-files"]],
  [Vector3(0,2.2,-5.35),"Valley   ·   Council",["bash",base+"westlands","toggle"]]]
 # Rear entrance
 targets.append([Vector3(0,1.52,5.08),"Doors   ·   Study options",[]])
 targets.append([mail,"Sealed letter   ·   Notifications",["omarchy-shell","notify-center","toggle"]])
 if cancel_build():return
 preload("res://dressing.gd").new().dress(self)
 preload("res://heritage.gd").new().fit(self)
 if cancel_build():return
 preload("res://artifacts.gd").new().fit(self)
 preload("res://loggia.gd").new().fit(self)

const Lighting=preload("res://lamplight.gd")
func batch_boxes():
 var groups={}
 var casters=preload("res://silhouette.gd").new()
 var detailed=cinema or "--bake" in OS.get_cmdline_user_args() or "--full-casters" in OS.get_cmdline_user_args()
 for ob in get_children():
  if ob is MeshInstance3D and ob.mesh in [meshes.box,meshes.rod,meshes.turned,meshes.cap6,meshes.cap8,meshes.cap12,meshes.orb,meshes.bead] and ob not in flames:
   var outside=ob.position.z< -10.
   var m=[ob.material_override,ob.mesh,outside,0 if outside else Lighting.partition(ob.position)]
   if not groups.has(m):groups[m]=[]
   groups[m].append(ob)
 for m in groups:
  var boxes=groups[m]
  if boxes.size()<2:continue
  var inst=MultiMeshInstance3D.new()
  inst.multimesh=MultiMesh.new()
  inst.multimesh.transform_format=MultiMesh.TRANSFORM_3D
  inst.multimesh.mesh=m[1]
  inst.material_override=m[0]
  if boxes.all(func(b):return b.position.z< -11. or (b.mesh==meshes.orb and b.scale.length()<.085)):inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  if !detailed and inst.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and casters.accepts(self,m[1]):
   inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   casters.collect(self,m[1],boxes)
  inst.multimesh.instance_count=boxes.size()
  for i in boxes.size():
   inst.multimesh.set_instance_transform(i,boxes[i].transform)
   boxes[i].queue_free()
  add_child(inst)
 casters.install(self)

# The adapter ignores the engine's earlier empty and boot buffers. Set
# this only after restore(), with our actual camera about to be drawn.
func mark_scene():
 if control.is_empty():return
 var marker=FileAccess.open(control+".scene",FileAccess.WRITE)
 if marker:
  marker.close()
  print("WESTLANDS_RESTORED")

func announce():
 # The restored surface is already submitted. While the shell confirms
 # the new view, avoid queueing another expensive draw in front of it.
 # Incoming input and the normal view-state message end this immediately.
 if OS.get_cmdline_user_args().has("--entrance"):arda.submitted(Time.get_ticks_msec())
 print("WESTLANDS_READY")
 print("WESTLANDS_MUTE ",int(mute))
 broadcast()

func broadcast():
 if !desktop:return
 var gains=[roundi(world_gain*100)]
 for v in levels:gains.append(roundi(v*100))
 print("WESTLANDS_MIX ",JSON.stringify({"levels":gains,"background":background_audio,"duck":duck_music,"clock":clock_mode,"scale":roundi((arda.detail if arda.began>=0 else get_viewport().scaling_3d_scale)*100),"hints":aid,"sky":air.sky_label,"phase":air.air_mass.phase(),"weather":air.mode,"piece":score.caption()}))

func mark_changes():
 dirty=true
 last_change=Time.get_ticks_msec()
 broadcast()

# The room may still own the seat while its marked page is loading.
# Each ribbon can be folded once, only before the next focus enter.
var ribbon_visit:=0
var fold_until:=0
func open_leaf(name):
 stop_flight()
 release()
 chosen=-1
 save_state()
 if !desktop:return
 fold_until=0
 if name=="red-ribbon" or name=="gold-ribbon":
  ribbon_visit+=1
  fold_until=Time.get_ticks_msec()+1200
  print("WESTLANDS_OPEN ",name," ",ribbon_visit)
 elif name=="lamplight" and in_frame(preload("res://lamplighter.gd").SOURCE):
  navigator.lantern.present(self)
 else:print("WESTLANDS_OPEN ",name)

func shell_action(arg):
 var d=OS.get_environment("HOME")+"/.config/omarchy/themes/lord-of-the-rings/shell.qml"
 OS.create_process("qs",["ipc","-p",d,"call","fellowship",arg])

func dashboard():
 release()
 resume()
 shell_action("toggle")

func check_shell(force=false):
 if !force and Time.get_ticks_msec()<next_poll:return
 next_poll=Time.get_ticks_msec()+34
 if !FileAccess.file_exists(control):return
 var cmd=FileAccess.get_file_as_string(control)
 DirAccess.remove_absolute(control)
 for line in cmd.split("\n",false):
  handle_command(line)

func present_letter(token):
 await RenderingServer.frame_post_draw
 if !quitting:print("WESTLANDS_FITTED ",token," ",int(lectern.enabled and !covered and !locked))

# This acknowledgement controls paint only. The Council can take a
# keystroke, launch a client or cancel before the stand has been drawn.
func stand_drawn(serial:int):
 await RenderingServer.frame_post_draw
 if !quitting and !locked and lectern.enabled:print("WESTLANDS_BLOT ",serial)

var shelved=false
var shelf_started=0
var old_mute=false

func retire():
 if shelved or quitting:return
 shelved=true
 held=false
 covered=true
 veiled=false
 stop_flight()
 release()
 if drawer.visible:drawer.shut()
 if lectern.enabled:lectern.shut()
 spy.leave()
 lookout.leave()
 menu=false
 panel.hide()
 arda.stop()
 save_state()
 old_mute=AudioServer.is_bus_mute(0)
 AudioServer.set_bus_mute(0,true)
 locked=true
 mix_audio(false)
 firelight.clear()
 park_render(true)
 Engine.max_fps=30
 shelf_started=Time.get_ticks_msec()

func reopen():
 if !shelved or quitting:return
 shelved=false
 locked=false
 covered=true
 held=false
 return_until=0
 return_stand=""
 wake_frames()
 arda=preload("res://arda.gd").new()
 Engine.max_fps=30
 idle_time=0.
 clock_min=-1
 cycle_sky()
 mix_audio(false)
 AudioServer.set_bus_mute(0,old_mute)
 RenderingServer.frame_pre_draw.connect(mark_scene,CONNECT_ONE_SHOT)
 RenderingServer.frame_post_draw.connect(announce,CONNECT_ONE_SHOT)

func handle_command(cmd):
 if quitting:return
 if desktop and cmd=="shelve":
  retire()
  return
 if desktop and cmd=="reopen":
  reopen()
  return
 if shelved:
  if cmd=="stop":leave()
  return
 if desktop and cmd=="gate-busy":
  arda.reserve()
  return
 if desktop and cmd=="gates-clear":
  arda.cleared()
  return
 if desktop and cmd=="withdraw":
  stop_flight()
  release()
  menu=false
  panel.hide()
  held=false
  veiled=false
  covered=false
  wake_frames()
  return
 if desktop and cmd.begins_with("passage "):
  arda.start(self,cmd)
  return
 if cmd.begins_with("blot "):
  var args=cmd.split(" ",false)
  if !desktop or locked or args.size()!=6 or !args[1].is_valid_int():return
  var number=args[1].to_int()
  if number<1 or number>2147483647:return
  wake_frames()
  return_until=0
  spy.leave()
  lookout.leave()
  lectern.lift(self,"lectern "+" ".join(args.slice(2)),false,true)
  stand_drawn(number)
  return
 if cmd.begins_with("floorpath "):
  travel.tray(self,cmd.split(" ",false))
  return
 if cmd.begins_with("ribbons "):
  navigator.tie(JSON.parse_string(cmd.substr(8)))
  return
 if cmd.begins_with("fit "):
  var args=cmd.split(" ",false)
  if args.size()!=6 or !args[1].is_valid_int():return
  var token=args[1].to_int()
  if !drawer.visible or drawer.closing or drawer.ticket!=token or locked or covered:
   print("WESTLANDS_FITTED ",token," 0")
   return
  wake_frames()
  lectern.change(self,"lectern "+" ".join(args.slice(2)))
  present_letter(token)
  return
 if arda.waiting and cmd in ["covered","veiled","hibernate"]:arda.waiting=0
 if cmd in ["covered","veiled","draw","hold"]:
  # A change of keyboard owner need not redraw the stand behind it.
  # Geometry, hover, wake, lock and return to the room still invalidate it.
  if cinema or !lectern.enabled or !covered or !parked or Time.get_ticks_msec()>=desk_refresh:wake_frames()
 elif cmd in ["uncovered","hibernate","awaken","stop"] or cmd.begins_with("lectern "):wake_frames()
 if cmd.begins_with("slips ") or cmd.begins_with("stow "):
  drawer.receive(cmd)
  return
 if cmd.begins_with("mark-stand "):
  var frame=cmd.substr(11)
  return_stand=frame if frame.get_slice(" ",0) in ["lectern","stay","carry"] and frame.get_slice_count(" ") in [5,6,7] else ""
  return
 if cmd=="fold-stand":
  return_until=0
  wake_frames()
  lectern.lower(Time.get_ticks_msec())
  return
 var stand=cmd.get_slice(" ",0)
 if stand in ["lift","rest","carry","stay"] and cmd.contains(" "):
  return_until=0
  wake_frames()
  spy.leave()
  lookout.leave()
  lectern.lift(self,"lectern "+cmd.substr(stand.length()+1),stand in ["lift","carry"],stand in ["carry","stay"])
  return
 if cmd.begins_with("lectern "):
  return_until=0
  if cmd!="lectern off":
   spy.leave()
   lookout.leave()
  lectern.change(self,cmd)
  return
 if cmd.begins_with("inlay "):
  if lectern.enabled:
   lectern.point(clampi(cmd.substr(6).to_int(),0,8))
   if !locked and !held:
    wake_frames()
    allow_hold_after=Time.get_ticks_msec()+216
  return
 if cmd.begins_with("agents "):
  var data=JSON.parse_string(cmd.substr(7))
  if data is Array:navigator.show_agents(data)
  return
 if cmd.begins_with("shelves "):
  var value=cmd.trim_prefix("shelves ")
  if value.is_valid_int() and value.to_int() in range(32):shelves.shown=value.to_int()
  return
 if cmd.begins_with("satchel "):
  var value=cmd.substr(8)
  if value.is_valid_int():satchel.count(value.to_int())
  return
 if cmd.begins_with("alarms "):
  var value=cmd.substr(7)
  if value.is_valid_int():navigator.alarm(value.to_int())
  return
 if cmd.begins_with("towns "):
  navigator.towns(cmd.split(" ",false))
  return
 if cmd.begins_with("machine "):
  var spec=cmd.split(" ",false)
  if spec.size()==6:
   on_battery=spec[4]=="1"
   navigator.vitals(spec)
  return
 if cmd.begins_with("hear "):
  var voice=cmd.substr(5)
  if voice.is_valid_int():
   listening.listen(self,voice.to_int())
   if OS.get_environment("WESTLANDS_LAB")=="1":
    print("WESTLANDS_PREVIEW ",voice," ",listening.channel," ",AudioServer.get_driver_name())
  return
 if cmd.begins_with("gain "):
  var terms=cmd.split(" ",false)
  if terms.size()!=3 or !terms[1].is_valid_int() or !terms[2].is_valid_int():return
  var channel=terms[1].to_int()
  var value=clampf(terms[2].to_float()*.01,0.,1.)
  if channel==0:master_slider.value=value
  elif channel>0 and channel<=levels.size():level_sliders[channel-1].value=value
  else:return
  mix_audio()
  mark_changes()
  return
 if cmd.begins_with("glass "):
  if locked or quitting:return
  var glass=cmd.split(" ")
  if glass.size()!=3 or glass[1] not in ["0","1","2"] or glass[2] not in ["0","1","2","3"]:return
  var pupil=glass[2].to_int()
  if glass[1]=="2":
   if pupil>=3:return
   var detail=[.55,.70,1.][pupil]
   if !is_equal_approx(get_viewport().scaling_3d_scale,detail):
    apply_scale(detail)
    effect(1)
    mark_changes()
  else:navigator.hours.choose(glass[1].to_int(),pupil)
  return
 if cmd.begins_with("boiling "):
  blaze.boiling(maxi(0,cmd.substr(8).to_int()))
  return
 if cmd.begins_with("letters "):
  var seal=cmd.substr(8)
  var n=seal.to_int() if seal.is_valid_int() else -1
  letter.material_override.emission_energy_multiplier=1.8 if n>0 else .04
  targets[7][1]="Sealed letter   ·   "+(str(n)+" unread" if n>=0 else ("Quiet" if seal=="quiet" else "Notifications"))
  courier.change(n)
  return
 if cmd.begins_with("usage "):
  var value=cmd.substr(6).to_int()
  gem.set_shader_parameter("warning",1. if value>=90 else 0.)
  targets[0][1]="Seeing stone   ·   Agents"+("   ·   Highest limit %d%% used"%value if value>=0 else "")
 match cmd:
  "lamp low","lamp high":navigator.lantern.change(cmd=="lamp high")
  "hold":held=true
  "draw":held=false
  "covered","veiled":covered=true;veiled=cmd=="veiled";courier.cover(veiled);release();mix_audio(false)
  "uncovered":covered=false;veiled=false;courier.reveal();navigator.lantern.reach=Rect2();mix_audio()
  "hibernate":locked=true;courier.cover(false);blur();mix_audio(false)
  "awaken":locked=false;clock_min=-1;cycle_sky();mix_audio()
  "piece":listening.stop();score.next_piece();mark_changes()
  "notification":effect(4)
  "navigation":effect(3)
  "interaction":effect(1)
  "duck":duck_music=!duck_music;refresh_options();mark_changes()
  "background":background_audio=!background_audio;refresh_options();mark_changes()
  "weather":air.mode=(air.mode+1)%4;refresh_options();mark_changes()
  "time":clock_mode=(clock_mode+1)%4;refresh_options();mark_changes()
  "scale":quality();mark_changes()
  "hints":aid=!aid;mark_changes()
  "playing":music_elsewhere=true
  "paused":music_elsewhere=false
  "stop":leave()
  "home":reset()
  "mute":toggle_audio();save_state()
  "options":open_menu()
  "rest":release();resume()
  "desk":resume();survey(0)
  "valley":resume();survey(3)
  "entrance":resume();survey(4)
  "hearth":resume();survey(1)
  "stacks":resume();survey(2)
  "threshold":resume();survey(6)
  "doors":resume();survey(5)
  "atlas":resume();survey(7)
  "choir":resume();survey(8)
  "loft":resume();survey(9)
  "observatory":resume();survey(10)
  "cabinet":resume();survey(11)
  "spyglass":spy.request()
  "drawer":drawer.request()

func label(n,p,size):
 n.position=p
 n.add_theme_font_override("font",preload("res://Cinzel.ttf"))
 n.add_theme_font_size_override("font_size",size)
 n.add_theme_color_override("font_color",Color("ffe6ac"))
 n.add_theme_constant_override("outline_size",7)
 n.add_theme_color_override("font_outline_color",Color("090e10"))
 add_child(n)

func marker():
 var icon=Label.new()
 label(icon,Vector2.ZERO,24)
 icon.text="◇"
 icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
 marks.append(icon)

func setup_ui():
 listening.mount(self)
 for target in targets:marker()
 label(cursor,Vector2.ZERO,21)
 label(hint,Vector2.ZERO,17)
 label(status,Vector2(24,22),16)
 add_child(panel)
 var style=StyleBoxFlat.new()
 style.bg_color=Color("091c1ef5")
 style.border_color=Color("d8aa5e")
 style.set_border_width_all(2)
 style.set_content_margin_all(24)
 style.set_corner_radius_all(12)
 panel.add_theme_stylebox_override("panel",style)
 var col=VBoxContainer.new()
 col.add_theme_constant_override("separation",6)
 col.add_theme_color_override("font_color",Color("ead7ab"))
 panel.add_child(col)
 var title=Label.new()
 title.text="   Rivendell   /   The wizard’s study   "
 title.add_theme_font_override("font",preload("res://Cinzel.ttf"))
 col.add_child(title)
 var master_label=Label.new()
 master_label.text="World volume"
 col.add_child(master_label)
 master_slider=HSlider.new()
 master_slider.max_value=1
 master_slider.step=.01
 master_slider.focus_mode=Control.FOCUS_NONE
 master_slider.value_changed.connect(func(value):world_gain=value;mix_audio())
 col.add_child(master_slider)
 for i in levels.size():
  var sound=AudioStreamPlayer.new()
  sound.stream=load("res://"+["24s","seal","48s","travel","letter"][i]+".ogg")
  sound.stream.loop=i==0
  sound.volume_db=-100.
  add_child(sound)
  sounds.append(sound)
  var lab=Label.new()
  lab.text=["Ambience","Interactions","Music","Navigation","Notifications"][i]
  var pair=HBoxContainer.new()
  col.add_child(pair)
  pair.add_child(lab)
  lab.custom_minimum_size.x=145
  var slider=HSlider.new()
  slider.focus_mode=Control.FOCUS_NONE
  slider.name="level"+str(i)
  slider.max_value=1
  slider.step=.01
  slider.value=levels[i]
  slider.value_changed.connect(func(value): levels[i]=value;mix_audio())
  slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  pair.add_child(slider)
  level_sliders.append(slider)
 for option in ["Clock","Duck","Background"]:
  var control_button=Button.new()
  control_button.focus_mode=Control.FOCUS_NONE
  col.add_child(control_button)
  match option:
   "Clock":
    hour_button=control_button
    hour_button.pressed.connect(func():clock_mode=(clock_mode+1)%4;refresh_options())
   "Duck":
    duck_button=control_button
    duck_button.pressed.connect(func():duck_music=!duck_music;refresh_options())
   "Background":
    ambient_button=control_button
    ambient_button.pressed.connect(func():background_audio=!background_audio;refresh_options())
 for entry in [["Mute / unmute world   ·   M",toggle_audio],["Cycle render resolution",quality],["Return to entrance   ·   Home",reset],["Resume   ·   Esc",resume],["The Council" if desktop else "Leave study",dashboard if desktop else leave]]:
  var button=Button.new()
  button.text=entry[0]
  button.focus_mode=Control.FOCUS_NONE
  button.pressed.connect(entry[1])
  col.add_child(button)
 panel.hide()

func apply_scale(value):
 var vp=get_viewport()
 vp.scaling_3d_scale=value
 if cinema or DisplayServer.get_name()=="headless":return
 # Prioritise the first few metres. Two cascades still put fine shadows
 # between the leaves of a book. Native rendering retains the full reach.
 finish.set_shader_parameter("full_clouds",value>=.8 or "--cloud-reference" in OS.get_cmdline_user_args())
 var daily=value<.8 and !(smoke and "--large-atlas" in OS.get_cmdline_user_args())
 sunlight.directional_shadow_max_distance=14. if daily else 20.
 sunlight.directional_shadow_split_1=.273 if daily else .295
 RenderingServer.directional_shadow_atlas_set_size(2048 if daily else 4096,true)
 vp.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA if daily else Viewport.SCREEN_SPACE_AA_DISABLED

func quality():
 var scale=get_viewport().scaling_3d_scale
 apply_scale(1. if scale<.6 else (.55 if scale<.8 else .7))
 if !desktop:bench=true

func refresh_options():
 hour_button.text="Light   ·   "+["Local time","Morning","Sunset","Midnight"][clock_mode]
 duck_button.text="Quiet music during media   ·   "+("On" if duck_music else "Off")
 ambient_button.text="Keep ambience while working   ·   "+("On" if background_audio else "Off")
 clock_min=-1
 cycle_sky()
 mix_audio()

# Settings are committed immediately. The sun and the colour of the air
# move towards them over a short interval, even after a second quick turn.
# Keep a monotonic timestamp so a lock cannot leave the sun halfway across.
var previous_hour=-1
var start_light=Vector3.ZERO
var target_light=Vector3.ZERO
var present_light=Vector3.ZERO
var light_time=-1
const LIGHT_TRAVEL=913

func sky_at(hour):
 var day=smoothstep(5.,7.6,hour)*(1.-smoothstep(17.,20.,hour))
 var sunset=exp(-pow((hour-18.)/1.34,2.))+exp(-pow((hour-6.1)/1.07,2.))
 return Vector3(day,sunset,clampf(161.+(hour-12.)*4.5,130.,196.))

func sky_between(a,b,t):
 var p=a.lerp(b,smoothstep(.0,1.,t))
 # Let a trace of the evening pass across the valley on a long change.
 if absf(a.x-b.x)>.66:
  var dusk=.74*sin(PI*t)*exp(-pow((p.x-.59)/.362,2.))
  p.y=maxf(p.y,dusk)
 return p

func advance_sky(now):
 if light_time<0:return
 var progress=clampf((now-light_time)/float(LIGHT_TRAVEL),.0,1.)
 if progress>=1.:
  light_time=-1
  set_sky(target_light)
 else:set_sky(sky_between(start_light,target_light,progress))

func cycle_sky():
 var now=Time.get_time_dict_from_system()
 var minute=now.hour*60+now.minute
 if clock_min==minute:return
 clock_min=minute
 var hour=[minute/60.,9.,18.,0.][clock_mode]
 var changed=previous_hour!=-1 and previous_hour!=clock_mode
 previous_hour=clock_mode
 target_light=sky_at(hour)
 if changed and !smoke:
  start_light=present_light
  light_time=Time.get_ticks_msec()
 if light_time<0:set_sky(target_light)
 else:advance_sky(Time.get_ticks_msec())

func set_sky(setting):
 present_light=setting
 var daylight=setting.x
 var dusk=setting.y
 var sun_angle=setting.z
 sunlight.light_energy=lerp(.13,1.14,daylight)
 sunlight.light_color=Color("84a8e5").lerp(Color("fff4d7"),daylight).lerp(Color("ffbd7e"),dusk*.72)
 var altitude=preload("res://irradiance.gd").sun_position(sun_angle,dusk,finish)
 sunlight.rotation_degrees=Vector3(-altitude,sun_angle,0.)
 horizon.set_shader_parameter("toward_sun",finish.get_shader_parameter("toward_sun"))
 cam.environment.ambient_light_energy=.27+.21*daylight
 horizon.set_shader_parameter("daylight",daylight)
 tower_lights.emission_energy_multiplier=lerp(5.2,.085,daylight)
 finish.set_shader_parameter("sun",daylight)
 finish.set_shader_parameter("azimuth",sun_angle)
 for books in shelves_light:books.set_shader_parameter("day",daylight)
 water.set_shader_parameter("day",daylight)
 clouds.set_shader_parameter("day",daylight)
 cam.environment.fog_light_energy=lerp(.08,.72,daylight)
 horizon.set_shader_parameter("dusk",dusk)
 gem.set_shader_parameter("daylight",daylight)
 gem.set_shader_parameter("dusk",dusk)
 lantern_glass.set_shader_parameter("sun",daylight)
 if navigator.lantern.glass:navigator.lantern.glass.set_shader_parameter("daylight",daylight)
 station.glow(daylight)
 spy.ring.set_shader_parameter("daylight",daylight)
 lectern.sky(daylight)
 air.choose(daylight,dusk)

func update_media_gain(dt):
 if !smoke:score.tick(dt)
 var goal=.06 if duck_music and music_elsewhere else 1.
 if media_gain!=goal:
  media_gain=move_toward(media_gain,goal,dt*1.2)
  mix_audio()
  if desktop and media_gain==goal:print("WESTLANDS_FADE ",roundi(100*media_gain))

func mix_audio(focused=get_window().has_focus()):
 arda.mix(self)
 for i in levels.size():
  var active=(!covered and focused) or (i==0 and background_audio) or i==3 or i==4
  var volume=levels[i]*world_gain*(media_gain if i==2 else 1.)
  var audible=!mute and !locked and active and volume>0.
  sounds[i].volume_db=linear_to_db(maxf(.00001,volume if audible else 0.))
  if i==0:sounds[i].stream_paused=!audible
  if i==2:score.focus(audible)
 listening.adjust(self)
 air.mix(focused)
 drawer.mix(focused)
 navigator.hours.clicker.volume_db=sounds[1].volume_db
 courier.mix()

func effect(i):
 # Only one-shot channels may be retriggered by a gesture.
 if i not in [1,3,4] or quitting or mute or locked or world_gain*levels[i]<=0:return null
 if !smoke:sounds[i].play()
 return sounds[i]

func toggle_audio():
 mute=!mute
 if desktop:print("WESTLANDS_MUTE ",int(mute));mark_changes()
 mix_audio()

func restore():
 if !smoke:config.load("user://study.cfg")
 score.bind(sounds[2],config,Time.get_time_dict_from_system().hour)
 score.changed.connect(broadcast)
 cam.position=travel.restore(config.get_value("study","position",start))
 yaw=config.get_value("study","yaw",0.)
 tilt=config.get_value("study","tilt",ENTRANCE[2])
 if !config.has_section_key("study","revision") or !allowed(cam.position):
  cam.position=start
  yaw=0.
  tilt=ENTRANCE[2]
 face(tilt,yaw)
 noted=cam.transform
 aid=config.get_value("study","hints",true)
 air.mode=clampi(config.get_value("study","weather",0),0,3)
 clock_mode=clampi(config.get_value("study","clock",0),0,3)
 if smoke:clock_mode=3 if OS.get_cmdline_user_args().has("--night") else 1
 world_gain=config.get_value("study","gain",.78)
 master_slider.value=world_gain
 duck_music=config.get_value("study","duck",true)
 background_audio=config.get_value("study","background_audio",false)
 refresh_options()
 mute=config.get_value("study","mute",false)
 apply_scale(config.get_value("study","resolution",.70))
 for i in levels.size():
  level_sliders[i].value=config.get_value("study",str(i),levels[i])
 mix_audio()
 if !smoke:
  sounds[0].play()
  mix_audio()
 air.start()
 get_window().focus_exited.connect(blur)
 get_window().focus_entered.connect(func():fold_until=0;Engine.max_fps=60;mix_audio())

func remember_walk():
 if !desktop or covered or locked or moving or lectern.enabled:return
 var now=Time.get_ticks_msec()
 if !cam.transform.is_equal_approx(noted):
  noted=cam.transform
  if !due_at:due_at=now+15000
  pause_at=now+825
 if due_at and !travel.adjusting and now>=mini(pause_at,due_at) and allowed(cam.position):
  save_state()

func save_state():
 if smoke:return
 noted=cam.transform
 due_at=0
 var state={"clock":clock_mode,"gain":world_gain,"duck":duck_music,"background_audio":background_audio,"revision":4,"hints":aid,"weather":air.mode,"position":cam.position,"yaw":yaw,"tilt":tilt,"mute":mute,"resolution":arda.detail if arda.began>=0 else get_viewport().scaling_3d_scale}
 score.save(config)
 for k in state:config.set_value("study",k,state[k])
 for i in levels.size():config.set_value("study",str(i),levels[i])
 if config.save("user://study.new")==OK:
  dirty=DirAccess.rename_absolute("user://study.new","user://study.cfg")!=OK
 else:dirty=true
 if dirty:last_change=Time.get_ticks_msec()

func blur():
 stop_flight()
 if desktop:
  menu=false
  panel.hide()
 release(!locked and !covered and drawer.transient_blur())
 save_state()
 Engine.max_fps=8
 mix_audio()

func _notification(what):
 if what==NOTIFICATION_WM_CLOSE_REQUEST and !shelved and !quitting:
  if desktop:
   release()
   save_state()
  else:leave()

var quitting=false
func _exit_tree():
 firelight.clear()

# Past this point there are no further attachments or seat requests.
# Shader compilation can continue inside the engine during cleanup.
func finish_drawing():
 RenderingServer.render_loop_enabled=false
 if desktop and !control.is_empty() and OS.get_cmdline_user_args().has("--entrance"):
  var receipt=FileAccess.open(control+".drain",FileAccess.WRITE)
  if receipt:receipt.close()

func leave():
 if quitting:return
 if !shelved:wake_frames()
 quitting=true
 arda.stop()
 # Never overwrite an external settings change during a retained interval.
 if !shelved or dirty:save_state()
 air.stop()
 for sound in sounds+[drawer.player,drawer.rustle,navigator.hours.clicker,courier.rustle]:
  sound.stop()
  sound.stream=null
 await get_tree().create_timer(.25).timeout
 if desktop:finish_drawing()
 get_tree().quit()

func stop_flight():
 if flight:flight.kill()
 moving=false

func survey(index):
 travel.adjusting=false
 chosen=-1
 stop_flight()
 release()
 effect(3)
 var shot=travel.landmark(index,get_viewport().get_visible_rect().size)
 if cam.position.is_equal_approx(shot[0]) and absf(wrapf(yaw-shot[1],-PI,PI))+absf(tilt-shot[2])<.0001:
  return
 var path=travel.route(cam.position,shot[0])
 if path==null:
  push_warning("No safe travel path from current position")
  return
 var length=path.get_baked_length()
 var course=travel.itinerary(path,length,Vector2(yaw,tilt),Vector2(shot[1],shot[2]),index)
 var seconds=maxf(.61,course[course.size()-1].z)
 moving=true
 flight=create_tween()
 flight.tween_method(func(u):
  var view=travel.approach(course,u)
  yaw=view.x
  tilt=view.y
  cam.position=path.sample_baked(view.z*length) if length>.0001 else shot[0]
  face(tilt,yaw)
 ,0.,1.,seconds)
 flight.tween_callback(func():
  cam.position=shot[0]
  yaw=shot[1]
  tilt=shot[2]
  face(tilt,yaw)
  moving=false
  idle_time=0.
  save_state()
 )

func reset():
 travel.adjusting=false
 chosen=-1
 stop_flight()
 cam.position=start
 yaw=0
 tilt=ENTRANCE[2]
 face(tilt,yaw)
 resume()

func release(keep_drawer=false,by_hand=false):
 just_aimed=by_hand and walking and aim_on_unlock
 aim_on_unlock=false
 detail_lens.normal(cam)
 if !keep_drawer:drawer.leave()
 lookout.leave()
 spy.leave()
 velocity=Vector3.ZERO
 walking=false
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func resume():
 save_state()
 menu=false
 panel.hide()
 release()

func use_target(click=null):
 if focus<0:return
 if focus in navigator.hours.controls:
  navigator.hours.turn(focus,Input.is_key_pressed(KEY_SHIFT),click)
  return
 release()
 if focus==navigator.pull:
  drawer.begin()
  return
 effect(1)
 if focus==navigator.star:
  lookout.begin()
  return
 if focus==navigator.optics:
  spy.begin()
  return
 var cmd=targets[focus][2]
 if cmd.is_empty():
  open_menu()
  return
 if desktop:
  var intent=["agents","files","browser","terminal","files","council","","notifications"][focus] if focus<8 else cmd[0]
  if Input.is_key_pressed(KEY_SHIFT) and intent in ["editor","terminal"]:
   intent="write" if intent=="editor" else "shell"
  if Input.is_key_pressed(KEY_SHIFT) and (intent=="files" or focus in shelves.controls):intent="folio"
  if Input.is_key_pressed(KEY_SHIFT) and intent=="reminder":intent="classicReminder"
  if intent:open_leaf(intent)
  return
 if focus>=8:return
 var args=cmd.slice(1)
 if OS.create_process(cmd[0],PackedStringArray(args))==-1:push_error("Could not open "+cmd[0])

func open_menu():
 if desktop:
  open_leaf("settings")
  return
 stop_flight()
 release()
 chosen=-1
 menu=true
 panel.show()

func capture():
 if !walking:
  walking=true
  just_aimed=false
  Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
  aim_on_unlock=desktop and get_window().has_focus() and !covered and !locked and DisplayServer.get_name()=="Wayland" and OS.has_environment("HYPRLAND_INSTANCE_SIGNATURE")
  if aim_on_unlock:get_viewport().warp_mouse(get_viewport().get_visible_rect().size*.5)

func cycle_objects(step):
 var order=[]
 var other=[]
 for i in targets.size():
  if !in_frame(targets[i][0]) or !navigator.available(i):continue
  # From the two tables a dial can be visible past the ink or the
  # lamps. Let the nearby seals take precedence. At the window both
  # dials must remain first even on a narrow screen.
  var at_window=i in navigator.hours.controls and absf(cam.position.x)<1.106
  if at_window or i in shelves.controls or (navigator.detail(i) and i!=navigator.gauge and cam.position.distance_to(targets[i][0])<2.08):
   order.append(i)
  else:
   other.append(i)
 order.append_array(other)
 var index=order.find(chosen)
 if index<0:index=-1 if step>0 else 0
 chosen=-1 if order.is_empty() else order[posmod(index+step,order.size())]
 focus=chosen

# Handle the optical instrument before GUI focus navigation consumes
# Shift+Tab. Only the focussed room can operate the instrument.
func _input(e):
 if arda.began>=0 or arda.waiting:arda.pass_on_input(e)
 # The first real key can arrive between a keyboard enter and the next
 # background tick. Read the shell's current state before deciding that
 # this press still belongs to an open Council. Never queue input.
 if desktop and covered and !locked and e is InputEventKey and e.pressed and !e.echo:
  check_shell(true)
 if desktop and veiled and !locked:navigator.lantern.touch(self,e)
 # A quick Escape can reach this window before the overlay takes focus.
 # Send only the matching action. Never capture or replay typed text.
 if fold_until>0 and e is InputEventKey and e.pressed and !e.echo and e.keycode==KEY_ESCAPE:
  if !locked and !e.ctrl_pressed and !e.alt_pressed and !e.meta_pressed and Time.get_ticks_msec()<fold_until:
   print("WESTLANDS_FOLD ",ribbon_visit)
   fold_until=0
   get_viewport().set_input_as_handled()
   return
  fold_until=0
 if just_aimed and e is InputEventMouseMotion:just_aimed=false
 # The first key or pointer button belongs to the room. Settling the
 # easel must never swallow a shortcut or hold up a requested walk.
 if lectern.enabled and (e is InputEventKey or e is InputEventMouseButton) and e.pressed:
  if desktop:check_shell(true)
  if lectern.folding:lectern.shut()
 if lectern.enabled or menu or !(spy.visible or lookout.visible or drawer.visible):return
 if desktop and (covered or locked or !get_window().has_focus()):return
 idle_time=.0
 var instrument=drawer if drawer.visible else (lookout if lookout.visible else spy)
 if instrument.respond(e):get_viewport().set_input_as_handled()

func _unhandled_input(e):
 if arda.leaving:return
 # A stationary pointer can still address this surface after the Council
 # has opened. Never let it start a second visit, turn a dial or walk.
 if lectern.enabled or (desktop and (veiled or locked)):return
 idle_time=0.
 if desktop and (e is InputEventKey or e is InputEventMouseButton):
  Engine.max_fps=60
 if spy.visible or lookout.visible or drawer.visible:return
 if !menu and detail_lens.event(self,e):return
 if e is InputEventKey and e.pressed and !e.echo:
  match e.keycode:
   KEY_F1,KEY_F2:
    if desktop and !menu:open_leaf("red-ribbon" if e.keycode==KEY_F1 else "gold-ribbon")
   KEY_H:
    if !menu:survey(11)
   KEY_O:
    if !menu:survey(10)
   KEY_J:
    if !menu:drawer.begin()
   KEY_T:
    if !menu:spy.begin()
   KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9:
    if !menu:survey(e.keycode-KEY_1)
   KEY_0:
    if !menu:survey(9)
   KEY_ESCAPE:
    if moving:
     stop_flight()
     return
    stop_flight()
    if menu:resume()
    else:open_menu()
   KEY_TAB,KEY_BACKTAB:
    if !menu and !moving:cycle_objects(-1 if e.shift_pressed or e.keycode==KEY_BACKTAB else 1)
   KEY_ENTER,KEY_KP_ENTER:
    if !menu and !moving and chosen>=0:use_target()
   KEY_BACKSPACE:
    if desktop:
     open_leaf("last")
     if !return_stand.is_empty() and !locked and !covered:
      # Present only the wood, without waiting to focus the real client.
      # If the last window closed in transit, give the room straight back.
      handle_command(return_stand)
      return_until=Time.get_ticks_msec()+390
   KEY_R:
    if desktop:open_leaf("roads")
   KEY_G:
    if desktop and !menu:open_leaf("satchel")
   KEY_SLASH:
    if desktop:open_leaf("find")
   KEY_M:toggle_audio()
   KEY_F3:bench=!bench
   KEY_HOME:reset()
   KEY_F11:
    if !desktop:get_window().mode=Window.MODE_WINDOWED if get_window().mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
   KEY_E:
    if !menu and !moving:use_target()
 if menu:return
 if e is InputEventMouseButton and e.pressed:
  if moving:
   stop_flight()
   save_state()
   return
  chosen=-1
  var frame=get_viewport().get_visible_rect().size
  var at=frame*.5 if just_aimed else e.position
  if !walking:select_object(at,frame)
  if e.button_index==MOUSE_BUTTON_LEFT and focus>=0 and !walking:use_target(at)
  elif e.button_index==MOUSE_BUTTON_RIGHT or e.button_index==MOUSE_BUTTON_LEFT:
   if walking:release(false,true)
   else:capture()
 if e is InputEventMouseMotion:chosen=-1
 if e is InputEventMouseMotion and walking:
  yaw-=e.screen_relative.x*.002*detail_lens.width
  tilt=clamp(tilt-e.screen_relative.y*.002*detail_lens.width,-1.43,1.43)

func face(pitch,angle):
 cam.rotation=Vector3(pitch,angle,0.)
 # Leave every part of the valley in the camera frustum. The eastern
 # towers are visible even from behind the sill, through a side arch.
 # The eye travels forward as the body leans out over the stone coping.
 var front=smoothstep(7.26,7.945,-cam.position.z)*smoothstep(.11,.91,cos(angle))
 var side=smoothstep(3.17,3.64,absf(cam.position.x))*smoothstep(5.73,6.35,-cam.position.z)*smoothstep(.23,.93,-sin(angle)*signf(cam.position.x))
 cam.v_offset=maxf(front,side)*smoothstep(.29,1.21,-pitch)*.647

func in_frame(pos):
 return !cam.is_position_behind(pos) and get_viewport().get_visible_rect().has_point(cam.unproject_position(pos))

func allowed(p):
 return travel.clear(p)

func key(k):
 return float(Input.is_physical_key_pressed(k))

func _process(dt):
 var keep_flame=false
 if light_time>=0:advance_sky(Time.get_ticks_msec())
 if desktop:
  check_shell()
  if shelved:
   # Complete at least two audio buffers with the private master silenced.
   # The shell may release its IPC streams after this receipt.
   if !quitting and shelf_started>=0 and Time.get_ticks_msec()-shelf_started>=92:
    var asleep=FileAccess.open(control+(".refuse" if dirty else ".sleep"),FileAccess.WRITE)
    if asleep:
     asleep.close()
     shelf_started=-1
   return
  if arda.began>=0:arda.tick(self)
  idle_time+=dt
  if quitting:return
  if dirty and Time.get_ticks_msec()-last_change>540:save_state()
  var active=get_window().has_focus() and !covered
  var fast=(active and (idle_time<9 or walking or courier.mode in [courier.IN,courier.AWAY])) or moving
  var now=Time.get_ticks_msec()
  # Let the new keyboard mode and camera settle before keeping the last buffer.
  # Process shell messages even when the compositor cannot see the room.
  # Opening the real editor should not have to contend with seven
  # identical frames. Let the stand and its input rail reach the compositor,
  # then give rendering time back to the incoming window.
  if return_until and (now>=return_until or locked):
   return_until=0
   lectern.shut()
   wake_frames()
  if lectern.rising>=0:
   lectern.swing(now,locked)
   fast=true
   if !locked:wake_frames()
  var settled=now>allow_hold_after or (lectern.enabled and !cinema and Engine.get_frames_drawn()>=stand_ready)
  var hold_frame=(locked or (covered and held and !moving)) and settled
  # In the writing pose the unoccluded scene is a narrow, stationary
  # surround. Keep the submitted buffer; update sunlight, flame and weather
  # without redrawing the whole valley for each cursor blink in another app.
  # The coals are visible below the easel. Keep the exposed fire alive
  # while plugged in. Full coverage still parks the renderer.
  var warm=lectern.at_hearth and !held and !on_battery and !locked
  keep_flame=(warm and covered and !cinema and settled and now>allow_hold_after and
    lectern.screens_fire and !lectern.hovering and !lectern.folding and
    lectern.rising<0 and light_time<0 and !blaze.last_minutes)
  if !keep_flame:firelight.clear()
  var reading_frame=covered and lectern.enabled and !hold_frame and !moving and settled and !warm
  if arda.waiting and now>=arda.waiting:arda.waiting=0
  var crossing=(arda.began>=0 or arda.waiting>0) and !covered and !moving and !locked and !lectern.enabled
  park_render(hold_frame or reading_frame or (crossing and arda.spare_frame(now)))
  var rested=7 if on_battery else (10 if idle_time>18. else 16)
  var limit=rested
  if covered:limit=3 if on_battery else (12 if lectern.enabled else 4)
  if covered and veiled and !held:limit=6 if on_battery else 16
  if keep_flame and firelight.field and firelight.field.visible:limit=20
  # The stand has two submissions before parking. Deliver them at the
  # walking rate even when the reference still covers the room.
  if fast or (covered and lectern.enabled and !settled and !cinema):limit=38 if on_battery else 60
  if crossing:limit=60
  if hold_frame:limit=11
  if reading_frame:limit=19
  Engine.max_fps=3 if locked else limit
  if locked:return
  if (hold_frame or reading_frame) and background_audio and !mute and levels[0]*world_gain>.0:
   air.listen(now)
  if reading_frame:
   update_media_gain(dt)
   if now<desk_refresh:return
   desk_refresh=now+(5100 if on_battery else 2200)
   cycle_sky()
   t+=.051
   air.update(.051,t)
   blaze.animate(t)
   station.tick()
   park_render(false)
   RenderingServer.force_draw()
   park_render(true)
   return
  if hold_frame:
   update_media_gain(dt)
   if now<redraw_at:return
   redraw_at=now+30000
   cycle_sky()
   air.update(.14,t)
   park_render(false)
   RenderingServer.force_draw()
   park_render(true)
   return
 elif !smoke and !get_window().has_focus():return
 if Engine.get_process_frames()%36==0:cycle_sky()
 update_media_gain(dt)
 t+=dt
 navigator.update(t)
 courier.update(dt)
 air.update(dt,t)
 for i in lamps.size():
  if lamps[i][0]!=blaze.lamp:lamps[i][0].light_energy=lamps[i][1]*(1+.042*sin(t*11+i)+.034*cos(t*15+i))
 navigator.lantern.update(dt,t)
 blaze.animate(t)
 if keep_flame:firelight.settle(self,Time.get_ticks_msec(),blaze.lamp.light_energy/1.58)
 station.tick()
 if arda.began>=0 and (arda.leaving or arda.overlay<.001):
  if arda.overlay<.001:
   cursor.hide()
   hint.hide()
   status.hide()
   for mark in marks:mark.hide()
  return
 var size=get_viewport().get_visible_rect().size
 panel.position=(size-panel.size)*.5
 if drawer.tick(dt,size) or lookout.tick(dt,size) or spy.tick(dt,size):return
 if lectern.enabled:
  cursor.hide()
  hint.hide()
  status.hide()
  for mark in marks:mark.hide()
  return
 var show_ui=!desktop or (!covered and get_window().has_focus() and (walking or idle_time<7. or chosen>=0))
 cursor.visible=!menu and show_ui
 hint.visible=!menu and show_ui
 status.visible=bench or (show_ui and !menu and aid)
 status.text=("Rivendell     "+Time.get_time_string_from_system().left(5))+("     Muted" if mute else "")
 if bench:status.text+="     %d fps   %.0f%%   %d draws"%[Engine.get_frames_per_second(),get_viewport().scaling_3d_scale*100,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]
 if menu:
  for mark in marks:mark.hide()
  return
 if desktop and (covered or !get_window().has_focus()) and !moving:
  for mark in marks:mark.hide()
  if !covered and idle_time<4. and aid:
   hint.visible=true
   hint.arrange("Click to explore     •     Super + R    Council",size)
  return
 if moving:
  if key(KEY_W)+key(KEY_S)+key(KEY_A)+key(KEY_D)+key(KEY_UP)+key(KEY_DOWN)+key(KEY_LEFT)+key(KEY_RIGHT)>0:stop_flight()
  else:
   for mark in marks:mark.hide()
   hint.visible=false
   return
 yaw+=(key(KEY_LEFT)-key(KEY_RIGHT))*dt*1.7*detail_lens.width
 tilt=clamp(tilt+(key(KEY_UP)-key(KEY_DOWN))*dt*1.4*detail_lens.width,-1.43,1.43)
 var advance=Vector3(key(KEY_D)-key(KEY_A),0,key(KEY_S)-key(KEY_W)).normalized().rotated(Vector3.UP,yaw)
 var speed=1.9+key(KEY_SHIFT)*1.74-key(KEY_CTRL)*.78
 velocity=velocity.move_toward(advance*speed,dt*(12. if advance.length_squared()>0 else 23.))
 var move=velocity*minf(dt,.055)
 if advance.length_squared()>0:
  if detail_lens.goal<1.:detail_lens.adjust(-24.,Vector2(.5,.5))
  chosen=-1
  capture()
 for delta in [Vector3(move.x,0,0),Vector3(0,0,move.z)]:
  if delta.length_squared()>0:cam.position=travel.walk(cam.position,delta)
 var crouch=key(KEY_CTRL)>0 and key(KEY_META)==0
 cam.position=travel.settle(cam.position,dt,move.length_squared()>0,crouch)
 face(tilt,yaw)
 remember_walk()
 detail_lens.tick(cam,size,dt)
 var point=size*.5 if walking or just_aimed else get_viewport().get_mouse_position()
 select_object(point,size)
 cursor.text="◇" if walking else ""
 cursor.position=(size-cursor.size)*.5
 var cue="WASD   Walk  +  look     •     Click   Free cursor     •     Tab   Objects     •     Z   Closer     •     Esc   Options"
 if detail_lens.open():cue="Wheel   Look closer     •     Z or Esc   Full view"
 if focus>=0:
  var action="Enter" if chosen>=0 else ("E" if walking else "Click or E")
  cue=action+"   ·   "+targets[focus][1]
  if focus in navigator.hours.controls:cue=navigator.hours.cue(focus,point,chosen>=0)
  if desktop and (focus==3 or "editor" in targets[focus][2]):cue+="     •     Shift + E    At the desk"
  if desktop and (focus in [1,4] or focus in shelves.controls):cue+="     •     Shift + E    File manager"
 if aid and focus>=0:
  cue+=("     •     Z   Full view" if detail_lens.open() else "     •     Z   Closer")
 hint.visible=hint.visible and (aid or focus>=0)
 if hint.visible:
  if focus>=0:hint.arrange(cue,size,cam.unproject_position(targets[focus][0]))
  else:hint.arrange(cue,size)

func select_object(point,size):
 var best=999.
 focus=-1
 for i in targets.size():
  var pos=targets[i][0]
  # At high power a visible enamel symbol can have its spindle out of frame.
  var clipped=detail_lens.open() and i in navigator.hours.controls and !cam.is_position_behind(pos)
  var visible_here=(clipped or in_frame(pos)) and navigator.available(i)
  marks[i].visible=visible_here and (chosen>=0 or Input.is_key_pressed(KEY_ALT))
  if !visible_here:continue
  marks[i].position=cam.unproject_position(pos)-marks[i].size*.5
  if i==courier.index:marks[i].position.y-=maxf(23.,size.y*.049/(cam.position.distance_to(pos)*detail_lens.width))
  var radius=radii[i]
  var priority=point.distance_to(cam.unproject_position(pos))*cam.position.distance_to(pos)*detail_lens.width/(size.y*.7*radius)
  # Keep the Council at the valley. The invisible part of the arch
  # must not steal a click on the paving when standing near the dials.
  if i==5:
   var reach=clampf(.362/maxf(.1,cam.position.distance_to(pos)),.04,.117)
   priority=point.distance_to(cam.unproject_position(pos))/(size.y*reach)
  if i in navigator.hours.controls:priority=navigator.hours.spot(i,point).length()/navigator.hours.HIT
  if priority>=1.:continue
  if navigator.detail(i):priority-=1.
  if priority<best:
   best=priority
   focus=i
 if chosen>=0 and navigator.available(chosen) and in_frame(targets[chosen][0]):focus=chosen
 for i in marks.size():
  if i==focus:
   marks[i].show()
   marks[i].text="✦"
   marks[i].modulate=Color("ffda72")
  else:
   marks[i].text="◇"
   marks[i].modulate=Color.WHITE


func check_daylight():
 var ok=true
 for h in [.0,7.5,9.,18.,21.]:
  for k in [.0,7.5,9.,18.,21.]:
   var a=sky_at(h)
   var b=sky_at(k)
   var old=a
   for i in 121:
    var mark=sky_between(a,b,i/120.)
    if !mark.is_finite() or absf(mark.x-old.x)>.015 or absf(mark.z-old.z)>.87:ok=false
    if mark.y<-.001 or mark.y>1.001 or absf(mark.y-old.y)>.07:ok=false
    if !sky_between(mark,b,.0).is_equal_approx(mark):ok=false
    old=mark
   if !old.is_equal_approx(b):ok=false
 print("Sun paths and interrupted changes ",ok)
 return ok

func exercise():
 for j in range(10):await get_tree().process_frame
 var initial=cam.position
 var down=InputEventKey.new()
 down.keycode=KEY_W
 down.physical_keycode=KEY_W
 down.pressed=true
 Input.parse_input_event(down)
 await get_tree().create_timer(.25).timeout
 var mouse=InputEventMouseMotion.new()
 mouse.relative=Vector2(76,-19)
 mouse.screen_relative=mouse.relative
 Input.parse_input_event(mouse)
 await get_tree().create_timer(.18).timeout
 print("Walking ",cam.position.distance_to(initial)," captured=",walking," yaw=",yaw," tilt=",tilt)
 down.pressed=false
 Input.parse_input_event(down)
 await get_tree().process_frame
 var passed=walking and cam.position.distance_to(initial)>.01 and abs(yaw)>.02
 focus=targets.find_custom(func(target):return target[2].is_empty())
 if focus<0:
  get_tree().quit(1)
  return
 use_target()
 print("Door options ",menu," quitting ",quitting)
 passed=passed and menu and !quitting
 handle_command("usage 96")
 handle_command("letters 3")
 handle_command("boiling 160")
 passed=passed and targets[navigator.kettle][1].contains("3 min") and targets[navigator.tea][1].contains("3 min")
 blaze.change_steam(blaze.valid_until+1)
 passed=passed and !targets[navigator.kettle][1].contains("Next reminder") and !targets[navigator.tea][1].contains("Next reminder")
 handle_command("boiling 43")
 passed=passed and targets[navigator.kettle][1].contains("under a minute")
 handle_command("boiling 0")
 passed=passed and !targets[navigator.kettle][1].contains("Next reminder") and !targets[navigator.tea][1].contains("Next reminder")
 handle_command("playing")
 passed=passed and music_elsewhere and targets[7][1].contains("3 unread") and targets[0][1].contains("96%")
 handle_command("paused")
 passed=passed and !music_elsewhere
 print("Options height ",panel.size.y," viewport ",get_viewport().get_visible_rect().size.y)
 resume()
 drawer.begin()
 for k in [KEY_TAB,KEY_TAB,KEY_ENTER]:
  var early_key=InputEventKey.new()
  early_key.keycode=k
  early_key.pressed=true
  drawer.respond(early_key)
 drawer.receive("slips "+str(drawer.ticket+1)+" 2 1 0")
 var letters_ok=drawer.slot==-1 and drawer.pending.size()==3
 drawer.receive("slips "+str(drawer.ticket)+" 2 1 0")
 letters_ok=letters_ok and drawer.slot==2 and drawer.pending.is_empty()
 drawer.receive("slips "+str(drawer.ticket)+" 2 1 -1")
 drawer.receive("slips "+str(drawer.ticket)+" 2 1 3")
 letters_ok=letters_ok and drawer.slot==-1 and !drawer.is_live(2)
 drawer.choose(1)
 drawer.action("move",4)
 blur()
 letters_ok=letters_ok and drawer.visible
 handle_command("hibernate")
 letters_ok=letters_ok and !drawer.visible
 handle_command("awaken")
 print("Writing drawer ordering, vacancy and lock ",letters_ok)
 passed=passed and letters_ok
 reset()
 await get_tree().create_timer(.3).timeout
 passed=check_daylight() and passed
 print("Exercise passed ",passed)
 get_tree().quit(0 if passed else 1)
