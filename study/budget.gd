extends RefCounted
# Interventions on the gallery camera cost a handful of seconds. Never used on
# the actual desktop. Record each full frame interval alongside viewport CPU and GPU timing.
var room
var out
var categories={}
var count={}
var shapes=[]
var sun
var options
var seconds=1.65

func register(name,node):
 if not categories.has(name):categories[name]=[]
 categories[name].append(node)

func collect():
 for node in room.find_children("*","GeometryInstance3D",true,false):
  if not node.is_visible_in_tree():continue
  if node.get_parent() is Camera3D:
   register("contact",node)
   continue
  var extent=node.global_transform*node.get_aabb()
  var behind=extent.get_center().z< -10.
  if behind:register("valley",node)
  if node.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:register("casters",node)
  if node in room.flames:
   register("fuel" if node.mesh is BoxMesh else "tapers",node)
  if node is Sprite3D or node is CPUParticles3D or node in room.flames:
   register("particles",node)
   continue
  var copies=1
  var mesh=null
  if node is MultiMeshInstance3D:
   mesh=node.multimesh.mesh
   copies=node.multimesh.instance_count
  elif node is MeshInstance3D:mesh=node.mesh
  if not mesh:continue
  var name=mesh.get_class()
  if mesh in [room.meshes.rod,room.meshes.turned,room.meshes.orb,room.meshes.bead,room.meshes.ring]:register("fittings",node)
  if node.material_override is ShaderMaterial and node.material_override.shader:
   var shader=node.material_override.shader.resource_path.get_file()
   if shader in ["wind.gdshader","leaves.gdshader","shower.gdshader"]:register("foliage",node)
   if shader in ["coal.gdshader","firebrick.gdshader","gate.gdshader"]:register(shader.get_basename(),node)
   name=shader+" "+name
  elif not node.get_parent()==room:
   name=node.get_parent().name.to_snake_case().get_slice("_",0)
   if name.begins_with("@"):name="material"
  if node.material_override is StandardMaterial3D and node.material_override.uv1_world_triplanar:
   register("stone",node)
  var region="far " if behind else "local "
  var key=region+name
  var qty=0
  for i in mesh.get_surface_count():
   if mesh is ArrayMesh:
    qty+=maxi(mesh.surface_get_array_index_len(i),mesh.surface_get_array_len(i))/3
   else:
    qty+=mesh.get_faces().size()/3
  if not count.has(key):count[key]=[0,0,0]
  count[key][0]+=qty*copies
  count[key][1]+=copies
  count[key][2]+=1
  if node.get_layer_mask_value(6) and qty*copies>2400:
   print("HEARTH ",qty*copies," ",key," ",extent.get_center()," ",extent.size)
  shapes.append([qty*copies,key,extent.get_center(),extent.size])
 var keys=count.keys()
 keys.sort_custom(func(a,b):return count[a][0]>count[b][0])
 for key in keys:
  if count[key][0]>15000:print("MESH ",key," triangles, copies, batches ",count[key])
 shapes.sort_custom(func(a,b):return a[0]>b[0])
 for i in mini(12,shapes.size()):print("DENSE ",shapes[i])

func clamp_scene(key,toggle):
 if key=="no-shafts":room.finish.set_shader_parameter("shaft_power",.0 if toggle else 1.)
 if key=="no-contact" and not room.cinema:room.finish.set_shader_parameter("strength",.0 if toggle else .68)
 if key=="no-fxaa" and not room.cinema:room.get_viewport().screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED if toggle else Viewport.SCREEN_SPACE_AA_FXAA
 if key=="no-sun-shadow":sun.shadow_enabled=not toggle
 if key=="two-splits":sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if toggle else options
 if key=="single-split":sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL if toggle else options
 if key=="no-shadows":
  sun.shadow_enabled=not toggle
  for light in room.lamps:
   if light[0].position.x< -3. and absf(light[0].position.z)<1.0:light[0].shadow_enabled=not toggle
 if key=="no-hearth-shadows":
  if room.blaze.lamp:room.blaze.lamp.shadow_enabled=not toggle
 if key=="dual" and room.blaze.lamp:room.blaze.lamp.omni_shadow_mode=OmniLight3D.SHADOW_DUAL_PARABOLOID if toggle else OmniLight3D.SHADOW_CUBE
 if key=="no-glow":room.cam.environment.glow_enabled=not toggle
 if key=="no-irradiance":room.finish.set_shader_parameter("traced",not toggle)
 if key=="no-lamps":
  for light in room.lamps:light[0].visible=not toggle
 if key=="low-res":room.get_viewport().scaling_3d_scale=.45 if toggle else .7
 if key=="high-res":room.get_viewport().scaling_3d_scale=1. if toggle else .7
 if key=="opaque":
  for name in ["foliage","particles"]:
   for n in categories.get(name,[]):n.visible=not toggle
 if categories.has(key):
  for n in categories[key]:n.visible=not toggle

func measure(key):
 clamp_scene(key,true)
 for i in 8:await RenderingServer.frame_post_draw
 var start=Time.get_ticks_usec()
 var last=start
 var times=[]
 var stamps=[]
 var rid=room.get_viewport().get_viewport_rid()
 while last-start<seconds*1e6:
  await RenderingServer.frame_post_draw
  var stamp=Time.get_ticks_usec()
  times.append((stamp-last)/1000.)
  stamps.append([stamp,times[-1],RenderingServer.viewport_get_measured_render_time_cpu(rid),RenderingServer.viewport_get_measured_render_time_gpu(rid),RenderingServer.get_frame_setup_time_cpu()])
  last=stamp
 var f=FileAccess.open(out+"/"+key.validate_filename()+".json",FileAccess.WRITE)
 if f==null:
  push_error("Could not save timings")
  return
 f.store_string(JSON.stringify(stamps))
 f.close()
 times.sort()
 print("TIMED ",key," fps=",snapped(times.size()*1e6/(last-start),.1),
   " median=",snapped(times[times.size()/2],.01)," p95=",snapped(times[int(times.size()*.95)],.01),
   " draws=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
   " primitives=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
 clamp_scene(key,false)

func run(r,directory):
 room=r
 out=directory
 var vp=room.get_viewport()
 RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(),true)
 r.apply_scale(.7)
 room.set_process(false)
 sun=room.sunlight
 options=sun.directional_shadow_mode
 for item in room.get_children():
  if item is Control:item.hide()
 if not OS.get_environment("STUDY_SECONDS").is_empty():seconds=maxf(.65,float(OS.get_environment("STUDY_SECONDS")))
 room.clock_mode=1
 room.clock_min=-1
 room.cycle_sky()
 # Hold the historic 2f163e0 pose fixed for cost comparisons across releases.
 room.cam.position=Vector3(0,1.68,3.78)
 room.face(.012,0.)
 for i in 20:await RenderingServer.frame_post_draw
 vp.get_texture().get_image().save_png(out+"/entry.png")
 collect()
 var tests=OS.get_environment("STUDY_VIEWS").split(",",false)
 if tests.is_empty():tests=PackedStringArray(["all","low-res","high-res","no-sun-shadow","two-splits","single-split","no-shadows","no-lamps","no-glow","contact","valley","fittings","foliage","particles","opaque","stone","again"])
 for key in tests:await measure(key)
 room.get_tree().quit()
