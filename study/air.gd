extends RefCounted

# Valley weather. No network request, location lookup, or reading a private forecast.
# The same broad weather front is present after reopening a session.
var room
var keeper=preload("res://keeper.gd").new()
var mode=0
var sky_label="Clear"
var moisture=0.
var storm=0.
var pavers
var stones
var coping
var arras=[]
var sun=1.
var dusk=0.
var motes
var drops
var breeze
var stream=[]
var boots=[]
var soft=[]
var step=AudioStreamPlayer.new()
var trail=AudioStreamPlayer.new()
var lead=true
var last_pos=Vector3.ZERO
var distance=0.
var last_step=0
var rng=RandomNumberGenerator.new()
var swifts=[]
var last_updated=0
var wilding:ShaderMaterial
var joinery=[]
var air_mass=preload("res://front.gd").new()
var gust_time=.0
var river
var torrents

func build(r):
 room=r
 rng.seed=8068837
 preload("res://weather.gd").mount(room.finish)
 for title in ["river","rain","birds","firs","eaves"]:
  var sound=AudioStreamPlayer.new()
  sound.stream=load("res://"+title+".ogg")
  sound.stream.loop=true
  sound.volume_db=-100.
  r.add_child(sound)
  stream.append(sound)
 for player in [step,trail]:
  r.add_child(player)
  player.volume_db=-100.
 for n in 5:boots.append(load("res://step"+str(n)+".ogg"))
 for n in 6:soft.append(load("res://soft"+str(n)+".ogg"))
 drops=MultiMeshInstance3D.new()
 var field=MultiMesh.new()
 field.transform_format=MultiMesh.TRANSFORM_3D
 field.mesh=QuadMesh.new()
 field.mesh.size=Vector2(.0064,.165)
 field.instance_count=6400
 for i in field.instance_count:
  var p=Vector3(rng.randf_range(-8.,8.),rng.randf_range(.0,11.),rng.randf_range(-24.,-5.96))
  if i<1280:p.z=rng.randf_range(-11.,-6.09)
  field.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*rng.randf_range(.64,1.4)),p))
 drops.multimesh=field
 drops.material_override=ShaderMaterial.new()
 drops.material_override.shader=preload("res://shower.gdshader")
 drops.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 drops.extra_cull_margin=6
 drops.hide()
 r.add_child(drops)
 passage()
 keeper.build(room)
 if "--bake" not in OS.get_cmdline_user_args() and "--no-motes" not in OS.get_cmdline_user_args():
  floating_grain()

func floating_grain():
 var swarm=MultiMeshInstance3D.new()
 var field=MultiMesh.new()
 field.transform_format=MultiMesh.TRANSFORM_3D
 field.mesh=QuadMesh.new()
 field.instance_count=1320
 var seedling=RandomNumberGenerator.new()
 seedling.seed=456209
 for i in field.instance_count:
  var p=Vector3(seedling.randf_range(-4.55,4.55),seedling.randf_range(.24,4.65),seedling.randf_range(-4.96,4.83))
  field.set_instance_transform(i,Transform3D(Basis.IDENTITY,p))
 motes=ShaderMaterial.new()
 motes.shader=preload("res://dust.gdshader")
 swarm.material_override=motes
 swarm.multimesh=field
 swarm.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 swarm.extra_cull_margin=.81
 room.add_child(swarm)
 if room.finish.get_shader_parameter("air_ready"):
  for key in ["air_ready","air_lux","air_origin","air_span"]:
   motes.set_shader_parameter(key,room.finish.get_shader_parameter(key))

func passage():
 var body=room.mat("222625")
 for i in 7:
  var bird=Node3D.new()
  room.add_child(bird)
  var torso=MeshInstance3D.new()
  torso.mesh=room.meshes.orb
  torso.material_override=body
  bird.add_child(torso)
  torso.scale=Vector3(.265,.075,.087)
  var wings=[]
  for s in [-1.,1.]:
   var side=MeshInstance3D.new()
   side.material_override=body
   var shape=SurfaceTool.new()
   shape.begin(Mesh.PRIMITIVE_TRIANGLES)
   var vertices=[Vector3(.084,0,0),Vector3(-.061,0,0),Vector3(.045,.04,.192*s),Vector3(-.16,.11,.354*s)]
   for index in [0,1,2,1,2,3,0,2,1,1,3,2]:shape.add_vertex(vertices[index])
   shape.generate_normals()
   side.mesh=shape.commit()
   bird.add_child(side)
   wings.append(side)
  swifts.append([bird,wings,rng.randf_range(0.,3.16)])

func flight(t):
 for i in swifts.size():
  var parts=swifts[i]
  var p=parts[2]
  var x=fposmod(36.+t*4.16-p*2.-i*.57,160.)-67.
  var f=sin(t*1.73+p)
  parts[0].visible=x<26. and x> -26. and sun>.31 and storm<.6
  if !parts[0].visible:continue
  parts[0].position=Vector3(x,1.6+sin(x*.159)*1.65+p*.48+.12*f,-30.+cos(x*.161)*4.8+i*.64)
  parts[0].rotation=Vector3(0,.58*sin(x*.161),.13*cos(x*.159))
  var beat=(.08+.59*smoothstep(-.45,.52,f))*sin(t*21.7+i*3.2)
  parts[1][0].rotation.x=beat
  parts[1][1].rotation.x=-beat

func start():
 last_pos=room.cam.position
 if !room.smoke:
  for player in stream:player.play()
 mix(room.get_window().has_focus())

func stop():
 for player in stream+[step,trail]:
  player.stop()
  player.stream=null
 boots.clear()
 soft.clear()

func choose(day,evening):
 sun=day
 dusk=evening
 var now=Time.get_unix_time_from_system()/3600.
 var cloud=sin(now*1.43+.27)+.41*sin(now*4.32+.61)+.22*sin(now*8.9+1.54)
 var local=Vector2(smoothstep(-.92,.56,cloud),smoothstep(.61,1.17,cloud))
 var front=[local,Vector2(.0,.0),Vector2(.95,.0),Vector2(1.,1.)][mode]
 if room.smoke and mode==0:front=Vector2(.16,.0)
 var old=sky_label
 var last_phase=air_mass.phase()
 sky_label="Rain" if front.y>.016 else ("Mist" if front.x>.56 else "Clear")
 # Account for any time behind a window before changing the target.
 # A request just made must not age by the last covered interval.
 if front!=air_mass.front and !room.smoke:weather_tick(Time.get_ticks_msec())
 air_mass.set_front(front,room.smoke)
 if room.desktop and (old!=sky_label or last_phase!=air_mass.phase()):room.broadcast()
 light()

func light():
 moisture=air_mass.veil
 storm=air_mass.rain
 var cloud=moisture
 var shade=air_mass.cloud
 var wind=air_mass.gust
 var ray=air_mass.sunlight()
 room.beacons.climate(sun,dusk,ray,air_mass.ground)
 var clear=Color("84a8e5").lerp(Color("fff4d7"),sun).lerp(Color("ffbd7e"),dusk*.72)
 room.sunlight.light_color=clear.lerp(Color("b9cbde"),shade*.84)
 room.sunlight.light_energy=lerpf(.108,1.06,sun)*ray
 room.sunlight.shadow_opacity=ray
 var env=room.cam.environment
 env.ambient_light_color=Color("cad7e0").lerp(Color("b8c9d5"),shade)
 env.ambient_light_energy=(.23+.22*sun)*(1.+.138*shade-.118*storm)
 env.fog_light_energy=lerpf(.052,.67,sun)*(1.-.44*shade)
 env.fog_density=.00067+.00105*cloud+.00114*storm
 room.horizon.set_shader_parameter("overcast",shade)
 room.gem.set_shader_parameter("overcast",shade)
 room.finish.set_shader_parameter("ceiling",shade)
 room.finish.set_shader_parameter("direct_light",ray)
 room.finish.set_shader_parameter("haze",cloud*1.51)
 room.finish.set_shader_parameter("rain",storm)
 var skylight=sun*(.31+.69*ray)*(1.-.46*shade)
 for wood in joinery:wood.set_shader_parameter("day",skylight)
 if wilding:
  wilding.set_shader_parameter("day",skylight)
  wilding.set_shader_parameter("draught",wind)
 for material in arras:material.set_shader_parameter("gust",.59+1.23*wind)
 if motes:
  for key in ["block","weights","toward_sun","afterglow"]:
   motes.set_shader_parameter(key,room.finish.get_shader_parameter(key))
  motes.set_shader_parameter("beam",sun*ray*(1.-.35*cloud))
  motes.set_shader_parameter("draft",.78+.66*wind)
 if stones:
  stones.set_shader_parameter("storm",air_mass.ground)
  stones.set_shader_parameter("sky",sun*(1.-.48*shade))
  stones.set_shader_parameter("evening",dusk*ray)
 if pavers:
  pavers.set_shader_parameter("daylight",sun)
  pavers.set_shader_parameter("glow",dusk*ray)
  pavers.set_shader_parameter("storm",air_mass.ground)
  pavers.set_shader_parameter("falling",storm)
  pavers.set_shader_parameter("ceiling",shade)
 if coping:
  coping.set_shader_parameter("storm",air_mass.ground)
  coping.set_shader_parameter("drops",storm)
 if torrents:
  torrents.set_shader_parameter("day",sun)
  torrents.set_shader_parameter("evening",dusk)
  torrents.set_shader_parameter("overcast",shade)
  torrents.set_shader_parameter("rain",air_mass.ground)
 if river:
  river.set_shader_parameter("swollen",air_mass.ground)
  river.set_shader_parameter("rain",storm)
 for veil in [room.clouds,room.water]:
  veil.set_shader_parameter("drift",.7+.38*cloud+wind*1.53)
  veil.set_shader_parameter("cloud",shade)
  veil.set_shader_parameter("downpour",storm)
 if room.botany.material:room.botany.material.set_shader_parameter("gust",.65+wind*2.37)
 if room.botany.crowns:room.botany.crowns.set_shader_parameter("gust",.517+wind*2.171)
 if room.botany.boughs:room.botany.boughs.set_shader_parameter("gust",.65+wind*2.37)
 if breeze:breeze.set_shader_parameter("gust",.56+wind*2.4)
 drops.visible=storm>.016
 drops.material_override.set_shader_parameter("rain",storm)
 drops.material_override.set_shader_parameter("sun",sun)
 drops.material_override.set_shader_parameter("wind",wind)

# Alternate players so a quick following step leaves the first heel's
# decay intact. Both belong exclusively to the navigation channel.
func plant(pos):
 var shoe=step if lead else trail
 lead=!lead
 var carpet=preload("res://rug.gd").inside(pos)
 var choices=soft if carpet else boots
 last_step=(last_step+rng.randi_range(1,choices.size()-1))%choices.size()
 shoe.stream=choices[last_step]
 if !room.smoke:shoe.play()
 return shoe

func weather_tick(now):
 var delta=clampf(.001*(now-last_updated),.0,60.) if last_updated>0 else .0
 last_updated=now
 # Integrate the gust instead of multiplying absolute shader time. The
 # view can miss a minute behind an editor without rewinding the cloud.
 var before=air_mass.gust
 var last_phase=air_mass.phase()
 var changed=air_mass.advance(delta)
 if changed and room.desktop and last_phase!=air_mass.phase():room.broadcast()
 gust_time+=delta*(.526+.4945*(before+air_mass.gust))
 return changed

func wind(now):
 # Interpolate the drift between weather samples at the display rate.
 var elapsed=.001*maxi(now-last_updated,0) if last_updated else .0
 var stamp=gust_time+elapsed*(.526+.989*air_mass.gust)
 room.finish.set_shader_parameter("wind_clock",stamp)
 room.clouds.set_shader_parameter("wind_clock",stamp)
 if torrents:torrents.set_shader_parameter("wind_clock",stamp)

func listen(now):
 # Background listening is opt-in. Keep sound on the front's clock even
 # if the compositor has no reason to draw another image for 30 seconds.
 if now-last_updated>=93 and air_mass.initialized:
  if weather_tick(now):
   light()
   mix(false)

func update(dt,t):
 var pos=room.cam.position
 var moved=pos.distance_to(last_pos)
 last_pos=pos
 if moved>.0001 and moved<.77 and (room.walking or room.moving):
  distance+=moved
  if distance>.709:
   distance=fmod(distance,.709)
   if !room.smoke and step.volume_db> -89:plant(pos)
 var now=Time.get_ticks_msec()
 if now-last_updated>=96 or moved>.022:
  if weather_tick(now):light()
  mix(room.get_window().has_focus())
 wind(now)
 flight(t)
 if keeper.ready:
  keeper.at(12.98+t if room.smoke else Time.get_unix_time_from_system(),sun,air_mass.gust)

func mix(focused):
 if room.sounds.size()<5 or room.quitting:return
 var audible=!room.mute and !room.locked
 var active=audible and (focused or room.moving) and !room.covered
 var gain=room.levels[0]*room.world_gain if active or (audible and room.background_audio) else 0.
 var outside=smoothstep(1.,7.,-room.cam.position.z)
 var fireplace=room.cam.position.distance_to(Vector3(-3.95,.8,0))
 var hearth=lerpf(1.19,.47,smoothstep(.89,5.8,fireplace))
 var interior=room.sounds[0]
 # Match a very quiet field recording with the river, retaining ample headroom.
 volume(interior,gain*hearth*lerpf(12.6,1.35,outside))
 volume(stream[0],gain*lerpf(.061,.87,outside)*(1.+.163*air_mass.ground))
 volume(stream[1],gain*storm*lerpf(.56,1.25,outside))
 var canopy=clampf(sun+dusk*.28,0.,1.)*(1.-storm)*(1.-.83*air_mass.cloud)
 volume(stream[2],gain*canopy*lerpf(.13,.81,outside))
 volume(stream[3],gain*air_mass.gust*lerpf(.137,1.12,outside))
 # The last drops fall from the eaves after the rain moves off.
 var eaves=1.-smoothstep(.83,5.71,abs(room.cam.position.z+5.992))
 volume(stream[4],gain*air_mass.ground*(1.-.71*storm)*lerpf(.14,.94,eaves))
 var tread=room.world_gain*room.levels[3] if active else 0.
 for player in [step,trail]:
  player.volume_db=linear_to_db(maxf(.00001,tread*(.824 if player.stream in soft else .95)))

func volume(player,gain):
 if player.stream==null:return
 player.volume_db=linear_to_db(maxf(.00001,gain))
 player.stream_paused=gain<=.00001
