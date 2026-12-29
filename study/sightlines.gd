extends RefCounted
# A deterministic camera run for comparing successive frames at the sill.
# Only loaded by the isolated gallery. Every frame uses the renderer.
var room
var vp
var out
var flags

# Check the ordinary camera, including the instant of crossing and both
# directions of travel. RenderingServer still culls each instance against
# the real frustum. No plane in the study can safely cull a whole mountain.
func verify(r):
 var tested=0
 for x in [-3.58,-.824,.0,.809,.811,2.412,3.58]:
  for z in [-3.89,-4.77,-5.4315,-5.4325,-6.388,-7.88]:
   var p=Vector3(x,1.668,z)
   if !r.allowed(p):continue
   r.cam.position=p
   for yaw in [-1.712,-.833,-.316,.0,.43,.833,1.711,PI]:
    for pitch in [-.621,.021,.13999,.14001,.691]:
     r.face(pitch,yaw)
     if !r.cam.get_cull_mask_value(4) or !r.cam.get_cull_mask_value(1):
      push_error("Hidden part of the valley at "+str(p)+" "+str(yaw)+" "+str(pitch))
      return false
     tested+=1
 print("Views across the valley ",tested)
 return tested>=480

func climate(hour,sky):
 room.clock_mode=hour
 room.air.mode=sky
 room.clock_min=-1
 room.cycle_sky()
 room.navigator.hours.update(true)

func put_eye(point,az,el):
 room.cam.position=point
 room.face(el,az)

func still(name):
 for count in 3:await RenderingServer.frame_post_draw
 var picture=vp.get_texture().get_image()
 var code=picture.save_png(out+"/"+name+".png")
 if code!=OK:push_error("Missing image "+name)

func raw(record):
 var frame=vp.get_texture().get_image()
 frame.convert(Image.FORMAT_RGB8)
 record.store_buffer(frame.get_data())

func before():
 # Cross both limits separately. The one-millimetre separation keeps
 # the visible geometry on almost exactly the same pixels at each angle.
 for side in [0,1]:
  for i in 11:
   var yaw=(i-5.)*.276
   for slip in [-1.,1.]:
    var z=-5.432+slip*.0005 if side==0 else -4.77
    var pitch=.087 if side==0 else .14-slip*.00004
    var p=Vector3(.0,1.68,z)
    put_eye(p,yaw,pitch)
    var key=("sill" if side==0 else "look")+"%02d"%i+("b" if slip>0 else "a")
    print("PAIR ",key," sector ",room.cam.get_cull_mask_value(4)," valid ",room.allowed(p))
    await still(key)

func walk(label,west):
 var f=FileAccess.open(out+"/"+label+".rgb",FileAccess.WRITE)
 var notes=FileAccess.open(out+"/"+label+".tsv",FileAccess.WRITE)
 if !f or !notes:
  push_error("Cannot record "+label)
  return
 # Start behind the arches, look out and cross. Look up on the return
 # through the passage, then walk out again with the skyline held still.
 var count=330
 var invalid=0
 var previous=null
 var sign_n=1. if west else -1.
 room.cam.fov=68.
 for j in count:
  var t=j/30.
  var forward=smoothstep(.2,3.0,t)-smoothstep(4.52,7.18,t)+smoothstep(8.36,10.72,t)
  var yaw=sign_n*(.11+.723*smoothstep(.0,1.36,t)+.542*smoothstep(2.27,4.04,t)-.901*smoothstep(4.14,6.34,t))
  var pitch=.052-.208*smoothstep(2.05,3.48,t)+.281*smoothstep(3.57,5.43,t)+.108*smoothstep(6.73,7.58,t)-.174*smoothstep(7.58,8.28,t)
  var point=Vector3(.0,1.662+.011*sin(10.8*t)*forward,lerpf(-3.668,-7.55,forward))
  put_eye(point,yaw,pitch)
  if !room.allowed(point):invalid+=1
  var mask=room.cam.get_cull_mask_value(4)
  if previous!=mask:print("CROSS ",label," ",j," ",mask," ",point," ",yaw," ",pitch)
  previous=mask
  room.t=t+12.8
  room.air.update(1./30.,room.t)
  room.navigator.update(room.t)
  room.blaze.animate(room.t)
  await RenderingServer.frame_post_draw
  raw(f)
  notes.store_line("%d\t%.7f\t%.7f\t%.7f\t%.7f\t%.7f\t%d"%[j,point.x,point.y,point.z,yaw,pitch,int(mask)])
 f.close()
 notes.close()
 if invalid:push_error("Walk through invalid positions "+str(invalid))
 print("WALK ",label," ",count," ",vp.size.x," ",vp.size.y)

func lenses():
 var visits=OS.get_environment("WESTLANDS_TOWERS")
 if visits.is_empty():visits="0,2,5,9"
 var sizes=[44.]
 for step in range(2,-5,-1):sizes.append(23.6*pow(1.273,step))
 sizes.append(8.6)
 for number in visits.split(",",false):
  var index=int(number)
  if index<0 or index>=room.beacons.lights.size():continue
  for hour in ([1,3] if "--late" in flags else [1]):
   climate(hour,1)
   room.spy.begin(index)
   for notch in sizes.size():
    room.spy.aperture=sizes[notch]
    room.spy.tick(.2,vp.get_visible_rect().size)
    if room.spy.centred!=index:push_error("Incorrect instrument target")
    var size=vp.get_visible_rect().size
    for item in room.spy.labels:
     if item.visible and !Rect2(Vector2.ZERO,size).encloses(item.get_rect()):push_error("Lens label outside the viewport")
    var name="target-%02d-%d-%02d"%[index,hour,notch]
    var side=room.spy.field.size.y if room.spy.standalone else size.y
    var cone=tan(deg_to_rad(room.spy.eye.fov)*.5)*size.y/side
    if abs(cone-tan(deg_to_rad(sizes[notch])*.5))>.000001:push_error("Field of view changed with display size")
    var power=tan(deg_to_rad(room.cam.fov)*.5)/cone
    var shown=room.spy.labels[5].text if room.spy.labels[5].visible else room.spy.labels[2].text
    if !shown.contains("%.1f×"%power):push_error("Power indication disagrees with projection")
    print("GLASS ",name," ",room.spy.nominal," ","%.1f×"%power)
    await still(name)
   room.spy.leave()

func place_eye():
 var arrival=room.travel.LOOKS[10]
 put_eye(arrival[0],arrival[1],arrival[2])
 if !room.allowed(room.cam.position):push_error("Invalid perch")

func shutter():
 place_eye()
 var home=room.cam.global_transform
 for i in 5:await RenderingServer.frame_post_draw
 for i in 4:
  climate(1 if i%2==0 else 3,1 if i<2 else 3)
  for frame in 8:
   if frame==1:room.spy.begin(i+1)
   if frame==5:room.spy.leave()
   await RenderingServer.frame_post_draw
   var plate=vp.get_texture().get_image()
   var high=0.
   var mean=0.
   var mid=Vector2i(plate.get_size()/2)
   var width=mini(mid.x,mid.y)
   var count=0
   for x in range(-18,19):
    for y in range(-18,19):
     var v=plate.get_pixelv(mid+Vector2i(Vector2(x,y)*width/46.)).get_luminance()
     high=maxf(v,high)
     mean+=v
     count+=1
   print("SHUTTER ",i," ",frame," ",snapped(mean/count,.0001)," ",snapped(high,.001))
   if mean/count<.022 or high<.059:push_error("Empty view during handoff")
   if frame in [1,2,5] and plate.save_png(out+"/entry-%d-%d.png"%[i,frame])!=OK:push_error("Missing view")
  if vp.disable_3d or vp.get_camera_3d()!=room.cam or !home.is_equal_approx(room.cam.global_transform):
   push_error("Lost original camera")

func survey():
 var f=FileAccess.open(out+"/glass.rgb",FileAccess.WRITE)
 var record=FileAccess.open(out+"/glass.tsv",FileAccess.WRITE)
 if !f or !record:
  push_error("Missing output for lens recording")
  return
 place_eye()
 var home=room.cam.global_transform
 var count=360
 var number=0
 for i in 9:await RenderingServer.frame_post_draw
 for j in count:
  if j==25:room.spy.begin(1)
  if j in [40,47,54]:room.spy.zoom(1)
  if j==88:room.spy.turn(1)
  if j in [129,142,155,168,181,194,207]:room.spy.zoom(-1)
  if j in [253,261,269,277,285]:room.spy.zoom(1)
  if j==306:room.spy.turn(1)
  if j==340:room.spy.leave()
  if room.spy.visible:
   if j in range(62,86):room.spy.pan(Vector2(.0027,.0021))
   room.spy.tick(1./30.,vp.get_visible_rect().size)
   number+=1
  room.t=13.9+j/30.
  room.air.update(1./30.,room.t)
  room.navigator.update(room.t)
  room.blaze.animate(room.t)
  await RenderingServer.frame_post_draw
  raw(f)
  var view=room.spy.eye if room.spy.visible else room.cam
  record.store_line("%d\t%d\t%d\t%.7f\t%.7f\t%.7f"%[j,int(room.spy.visible),room.spy.centred,view.rotation.y,view.rotation.x,room.spy.nominal if room.spy.visible else view.fov])
 if vp.disable_3d or vp.get_camera_3d()!=room.cam or !home.is_equal_approx(room.cam.global_transform):
  push_error("Lost original camera")
 f.close()
 record.close()
 print("WALK glass ",count," ",vp.size.x," ",vp.size.y," lens ",number)

func capture_cost():
 climate(3 if "--midnight" in flags else 1,3 if "--rainfall" in flags else 1)
 var rid=vp.get_viewport_rid()
 var lens=rid
 var own=room.spy.get("glass")
 if own:lens=own.get_viewport_rid()
 RenderingServer.viewport_set_measure_render_time(rid,true)
 if own:RenderingServer.viewport_set_measure_render_time(lens,true)
 var record=FileAccess.open(out+"/timings.jsonl",FileAccess.WRITE)
 if !record:
  push_error("Missing timing log")
  return
 var modes=["home","wide","ordinary","high","sweep","homeward","return","close"]
 place_eye()
 var home=room.cam.global_transform
 for mode in modes:
  var durations=[]
  var lens_on=mode not in ["home","homeward","close"]
  var start=Time.get_ticks_usec()
  if lens_on:
   if !room.spy.visible:room.spy.begin(2)
   room.spy.aperture=44. if mode=="wide" else (8.6 if mode=="high" else 23.6)
   room.spy.tick(.2,vp.get_visible_rect().size)
  else:
   room.spy.leave()
  await RenderingServer.frame_post_draw
  var initial=(Time.get_ticks_usec()-start)*.001
  for i in 10:await RenderingServer.frame_post_draw
  if !lens_on and (vp.disable_3d or vp.get_camera_3d()!=room.cam or !home.is_equal_approx(room.cam.global_transform)):
   push_error("Lost original camera")
  var stamps=[]
  start=Time.get_ticks_usec()
  var last=start
  var focus=room.spy.bearing
  while last-start<3150000:
   room.t=12.8+(last-start)*.000001
   if mode=="sweep":
    room.spy.bearing=focus+Vector2(.242,.051)*sin((last-start)*.000002)
    room.spy.orient()
   if lens_on:room.spy.tick(1./30.,vp.get_visible_rect().size)
   room.air.update(1./30.,room.t)
   room.navigator.update(room.t)
   room.blaze.animate(room.t)
   await RenderingServer.frame_post_draw
   var now=Time.get_ticks_usec()
   durations.append((now-last)*.001)
   stamps.append([now,durations[-1],RenderingServer.viewport_get_measured_render_time_cpu(rid),
    RenderingServer.viewport_get_measured_render_time_gpu(rid),
    RenderingServer.viewport_get_measured_render_time_cpu(lens) if own and lens_on else .0,
    RenderingServer.viewport_get_measured_render_time_gpu(lens) if own and lens_on else .0])
   last=now
  durations.sort()
  var result={"pose":mode,"first_callback_ms":initial,"frames":durations.size(),"fps":snapped(durations.size()*1e6/(last-start),.1),
   "median":snapped(durations[durations.size()/2],.01),"p95":snapped(durations[int(durations.size()*.95)],.01),
   "draws":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
   "triangles":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)}
  print("TIMED ",JSON.stringify(result))
  result["stamps"]=stamps
  record.store_line(JSON.stringify(result))
 record.close()

func visit(r,path,args):
 room=r
 vp=r.get_viewport()
 out=path
 flags=args
 if !"--test" in args or !"--gallery" in args or !"--still-time" in args or !OS.get_environment("XDG_RUNTIME_DIR").get_file().begins_with("study-test."):
  r.get_tree().quit(4)
  return
 climate(3 if "--midnight" in args else 1,3 if "--rainfall" in args else 1)
 if "--threshold" in args:await before()
 if "--westward" in args:await walk("west",true)
 if "--eastward" in args:await walk("east",false)
 if "--glass-film" in args:await survey()
 if "--glass-cost" in args:await capture_cost()
 if "--show-depth" in args:
  room.finish.set_shader_parameter("preview_depth",true)
  room.spy.begin(2)
  await still("depth")
  # Sky is white in this false-colour view. The centre is the selected
  # tower, less than 65 metres away even at the most distant settlement.
  var buffer=vp.get_texture().get_image()
  var centre=buffer.get_pixelv(buffer.get_size()/2)
  if centre.g>.164 or centre.b<.63 or centre.r<.41:push_error("Missing lens depth")
  print("DEPTH SAMPLE ",centre)
  room.finish.set_shader_parameter("preview_depth",false)
  room.spy.leave()
 if "--shutter" in args:await shutter()
 if "--detail" in args:await lenses()
 print("SIGHTLINES COMPLETE")
 r.get_tree().quit()
