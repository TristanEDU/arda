extends RefCounted
# The flame volume sits among the actual wood. Each viewing ray ends on
# the nearest opaque crossbar or log. Candle wicks use their own meshes.
var r
var wax
var torches
var ember
var ground
var wood
var flame_shader
var pulses=PackedVector3Array()
var lamp
var steam
var infusion
var lip
var due=0
var valid_until=0
var last_minutes=0

func prepare(room):
 r=room
 wax=ShaderMaterial.new()
 wax.shader=preload("res://tallow.gdshader")
 wax.set_shader_parameter("flour",preload("res://medieval_blocks_03.jpg"))
 wax.set_shader_parameter("brass",preload("res://char.png"))
 wax.set_shader_parameter("scratches",preload("res://brown_leather_normal.jpg"))
 torches=ShaderMaterial.new()
 torches.shader=preload("res://wick.gdshader")
 ground=ShaderMaterial.new()
 ground.shader=preload("res://firebrick.gdshader")
 ground.set_shader_parameter("brick",preload("res://medieval_blocks_03.jpg"))
 ground.set_shader_parameter("carbon",preload("res://char.png"))
 ground.set_shader_parameter("chips",preload("res://medieval_blocks_03_normal.jpg"))
 ember=r.mat("ffa039","",1.76)
 wood=ShaderMaterial.new()
 wood.shader=preload("res://coal.gdshader")
 wood.set_shader_parameter("bark",preload("res://char.png"))
 wood.set_shader_parameter("cut",preload("res://tinder.png"))

func volume():
 if DisplayServer.get_name()=="headless":return
 var src=FileAccess.open("res://coals.volume",FileAccess.READ)
 if !src or src.get_buffer(4).get_string_from_ascii()!="WFG2":
  push_error("Missing baked hearth")
  return
 for i in 125:
  var power=src.get_float()
  var along=src.get_float()
  var height=src.get_float()
  pulses.append(Vector3(power,along,height))
 var raw=src.get_buffer(src.get_length()-src.get_position()).decompress(51200000,FileAccess.COMPRESSION_ZSTD)
 src.close()
 if raw.size()!=51200000:
  push_error("Incomplete convection field")
  return
 var planes:Array[Image]=[]
 var step=640*400
 for i in 200:
  planes.append(Image.create_from_data(640,400,false,Image.FORMAT_R8,raw.slice(step*i,step*(i+1))))
 var body=ImageTexture3D.new()
 if body.create(Image.FORMAT_R8,640,400,200,false,planes)!=OK:
  push_error("Cannot upload the hearth")
  return
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://fire.gdshader")
 flame_shader=mat
 mat.set_shader_parameter("heat",body)
 wood.set_shader_parameter("heat",body)
 var detail=NoiseTexture2D.new()
 detail.width=256
 detail.height=256
 detail.seamless=true
 var curls=FastNoiseLite.new()
 curls.seed=601
 curls.frequency=.054
 curls.fractal_octaves=3
 detail.noise=curls
 mat.set_shader_parameter("curl",detail)
 mat.set_shader_parameter("samples",58 if r.cinema else 38)
 mat.render_priority=-32
 var fire=MeshInstance3D.new()
 fire.mesh=BoxMesh.new()
 fire.mesh.size=Vector3(.656,1.4,2.24)
 fire.position=Vector3(-4.173,.983,0)
 fire.material_override=mat
 fire.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 r.add_child(fire)
 r.flames.append(fire)
 plume(detail)

func plume(curl):
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://vapour.gdshader")
 mat.set_shader_parameter("curl",curl)
 mat.render_priority=-18
 steam=MeshInstance3D.new()
 steam.mesh=BoxMesh.new()
 steam.mesh.size=Vector3(.434,.662,.558)
 steam.position=lip+Vector3(.049,.32,-.122)
 steam.material_override=mat
 steam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 steam.visible=false
 r.add_child(steam)
 var porcelain=ShaderMaterial.new()
 porcelain.shader=preload("res://infusion.gdshader")
 porcelain.set_shader_parameter("curl",curl)
 porcelain.render_priority=-18
 infusion=MeshInstance3D.new()
 infusion.mesh=BoxMesh.new()
 infusion.mesh.size=Vector3(.206,.302,.206)
 infusion.position=r.navigator.CUP+Vector3.UP*.15
 infusion.material_override=porcelain
 infusion.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 infusion.visible=false
 r.add_child(infusion)

func boiling(seconds):
 # Let a stale response expire even if the shell stops sending metadata.
 var now=Time.get_ticks_msec()
 due=now+seconds*1000 if seconds>0 else 0
 valid_until=now+40000
 change_steam(now)

func change_steam(now):
 var left=ceili(float(due-now)*.001) if now<valid_until else 0
 var minutes=ceili(left/60.) if left>0 else 0
 if minutes!=last_minutes and r.navigator.kettle>=0:
  last_minutes=minutes
  var hint="Kettle   ·   Set a reminder"
  if minutes>0:
   var eta="under a minute" if minutes==1 else ("~%d min"%minutes if minutes<=90 else "~%d h"%roundi(minutes/60.))
   hint="Kettle   ·   Next reminder in "+eta+"   ·   Set another"
  r.targets[r.navigator.kettle][1]=hint
  r.targets[r.navigator.tea][1]=hint.replace("Kettle","Tea")
 if left<=0:due=0
 if !steam:return
 steam.visible=left>0
 # The kettle marks any pending chime. The tea begins to give off
 # wisps in the last quarter hour. Both share one expiry time.
 infusion.visible=left>0 and left<=900
 if infusion.visible:infusion.material_override.set_shader_parameter("urgency",1.-smoothstep(5.,220.,float(left)))
 if left>0:
  var strength=1.-smoothstep(5.,96.,float(left))
  steam.material_override.set_shader_parameter("urgency",strength)

func animate(t):
 if due>0 and (last_minutes or steam):change_steam(Time.get_ticks_msec())
 if !flame_shader or !lamp:return
 var frame=fposmod(t*22.18,125.)
 var j=floori(frame)
 var glow=pulses[j].lerp(pulses[(j+1)%125],frame-j)
 flame_shader.set_shader_parameter("time_frames",frame)
 lamp.position=Vector3(-3.923,.827+(glow.z-.81)*.84,.012+glow.y*.74)
 lamp.light_energy=1.58*clampf(1.+.93*(glow.x-1.),.74,1.27)
 r.finish.set_shader_parameter("flame",glow.x)
 wood.set_shader_parameter("flux",glow.x)
 wood.set_shader_parameter("time_frames",frame)
 ground.set_shader_parameter("energy",Vector2(glow.x,glow.y))

# A shadow map for this small light should not submit every nail and
# handrail in the building because one of them is close to the fireplace.
# Only the local lamp uses this layer. The sun sees the original layer too.
func shadows():
 if !lamp or r.cinema or "--full-lamp" in OS.get_cmdline_user_args():return
 var extent=AABB(Vector3(-5.57,-.22,-2.89),Vector3(3.92,4.22,5.78))
 var bit=6
 for ob in r.find_children("*","GeometryInstance3D",true,false):
  if ob.is_queued_for_deletion() or !ob.visible:continue
  if ob.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:continue
  if ob is Sprite3D or ob is CPUParticles3D:continue
  if !ob.get_meta("near_fire",true):continue
  var box=ob.global_transform*ob.get_aabb()
  if !box.intersects(extent) or box.size.length()<.11:continue
  if ob is MultiMeshInstance3D:
   # Exclude small room-wide hardware, brass fillets and fabric fringes.
   var multi=ob.multimesh
   var mat=ob.material_override
   if multi.mesh in [r.meshes.rod,r.meshes.orb,r.meshes.bead] and (box.size.x>5.4 or box.size.z>7.):continue
   if mat is ShaderMaterial and mat.shader==preload("res://copper.gdshader") and multi.instance_count>99:continue
  ob.set_layer_mask_value(bit,true)
 lamp.shadow_caster_mask=1<<(bit-1)

func stack():
 # The back of the firebox darkens between the broken firebricks.
 for k in 8:
  var y=.337+.187*k
  for j in range(6+(k%2)):
   var width=.396+.0028*sin(3.8*j+5.1*k)
   var pos=Vector3(-4.47+sin(j*5.+k)*.004,y,-.992+j*.397-.198*(k%2))
   var stone=r.put(ground,pos,Vector3(.058,.1843,width-.0027))
   stone.rotation.x=.008*sin(j*4.+k)
 kettle()
 volume()

func bed():
 # The offline solver and both renderers use the same broken edges,
 # contact points and thicknesses. Only the gases need a clock.
 if !preload("res://carven.gd").new().build(r,"res://billets.oak",wood):
  push_error("Missing billets and coals")

# The sculpted spout in tools/kettle.py terminates here. A live reminder
# alone produces steam. Keep the anchor independent of the current camera.
func kettle():
 lip=Vector3(-4.095,.913,.493)+Vector3(.367,0,-.931).normalized()*.302+Vector3.UP*.257
 var patina=ShaderMaterial.new()
 patina.shader=preload("res://kettle.gdshader")
 patina.set_shader_parameter("mottled",preload("res://medieval_blocks_03.jpg"))
 patina.set_shader_parameter("hammered",preload("res://brown_leather_normal.jpg"))
 patina.set_shader_parameter("scorch",preload("res://char.png"))
 if !preload("res://carven.gd").new().build(r,"res://kettle.oak",patina):
  push_error("Missing kettle")

func candle(p,h):
 preload("res://chandler.gd").new().pour(r,p,h,wax)
 var wick=p+Vector3.UP*(h-.018)
 var curl=Vector3(cos(6.*p.x+11.*p.z),0.,sin(6.*p.x+11.*p.z))
 var stub=wick+Vector3.UP*.02+curl*.0019
 var tip=stub+Vector3.UP*.0062+curl*.0049
 r.beam(r.dark,wick,stub,.0041)
 r.beam(r.dark,stub,tip,.0035)
 r.put(ember,tip,Vector3(.0039,.0029,.0039),"orb")
 var centre=stub+Vector3.UP*.033+curl*.0014
 var fire=r.put(torches,centre,Vector3(.034,.073,.034),"bead")
 fire.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 r.flames.append(fire)
 r.glow(centre,"ff9639",.345)
