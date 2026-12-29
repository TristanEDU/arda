extends RefCounted
# The six directions seen from the centre of the beryl contribute to
# the room's specular lighting. The offline capture sees only 3D layers.
const MID=Vector3(-.98,1.43,-.49)
const PIXELS=512
const EXPOSURE=.188
const FACES=[Vector3.LEFT,Vector3.FORWARD,Vector3.RIGHT,Vector3.BACK,Vector3.UP,Vector3.DOWN]
const FILE_NAME="res://study.silver"
func orientation(axis):
 return Basis.looking_at(axis,Vector3.BACK if axis.y!=0. else Vector3.UP)

func capture(room,output):
 var view=room.get_viewport()
 room.set_process(false)
 room.cam.cull_mask=1|preload("res://lamplight.gd").MASK
 room.cam.position=MID
 room.cam.fov=90.
 room.cam.near=.024
 view.scaling_3d_scale=1.
 var settings=room.cam.environment
 settings.tonemap_mode=Environment.TONE_MAPPER_LINEAR
 settings.tonemap_exposure=EXPOSURE
 settings.glow_enabled=false
 settings.adjustment_enabled=false
 for item in room.get_children():
  if item is Control:item.hide()
 # The window has its project size until the layer is configured.
 for i in 24:
  await RenderingServer.frame_post_draw
  if view.get_window().size==Vector2i(PIXELS,PIXELS):break
 if view.get_window().size!=Vector2i(PIXELS,PIXELS):
  push_error("Use square "+str(PIXELS)+" capture. Received "+str(view.get_window().size))
  return 1
 var file=FileAccess.open_compressed(output+"/study.silver",FileAccess.WRITE,FileAccess.COMPRESSION_ZSTD)
 if file==null:return 1
 file.store_buffer("CAST1".to_ascii_buffer())
 file.store_32(PIXELS)
 for hour in [1,3]:
  room.clock_mode=hour
  room.clock_min=-1
  room.cycle_sky()
  var panel=Image.create_empty(PIXELS*3,PIXELS*2,false,Image.FORMAT_RGB8)
  for index in FACES.size():
   room.cam.basis=orientation(FACES[index])
   for i in (12 if index==0 else 4):await RenderingServer.frame_post_draw
   var portrait=view.get_texture().get_image()
   if portrait==null or portrait.get_size()!=Vector2i(PIXELS,PIXELS):
    push_error("Expected square view")
    return 1
   portrait.convert(Image.FORMAT_RGB8)
   panel.blit_rect(portrait,Rect2i(0,0,PIXELS,PIXELS),Vector2i(PIXELS*(index%3),PIXELS*int(index/3)))
  if panel.save_png(output+"/room-"+str(hour)+".png")!=OK:return 1
  file.store_buffer(panel.get_data())
  print("REFLECTION captured ",hour," ",panel.get_size())
 file.close()
 return 0

func light(material,stone,use_sky):
 if !FileAccess.file_exists(FILE_NAME):return false
 var reader=FileAccess.open_compressed(FILE_NAME,FileAccess.READ,FileAccess.COMPRESSION_ZSTD)
 if !reader or reader.get_buffer(5).get_string_from_ascii()!="CAST1" or reader.get_32()!=PIXELS:return false
 var textures={}
 for name in ["day","night"]:
  var count=PIXELS*PIXELS*6*3
  var data=reader.get_buffer(count)
  if data.size()!=count:return false
  var surface=Image.create_from_data(PIXELS*3,PIXELS*2,false,Image.FORMAT_RGB8,data)
  textures["cast_"+name]=ImageTexture.create_from_image(surface)
 reader.close()
 # The sky and the crystal share the same textures. Only the direct
 # reflection probe replaces the sky contribution in the cinema profile.
 for target in ([material,stone] if use_sky else [stone]):
  target.set_shader_parameter("scale",1./EXPOSURE)
  for key in textures:target.set_shader_parameter(key,textures[key])
  target.set_shader_parameter("silver",true)
 return true
