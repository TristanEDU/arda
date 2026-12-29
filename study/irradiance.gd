extends RefCounted
## Three static grids and a time-varying field of sunlight. Densest close
## to the table where one finger separates an object from its neighbour.
## Only the packed textures are shipped, without the ray tracer or scene dumps.
static func mount(material):
 if DisplayServer.get_name()=="headless" or OS.get_cmdline_user_args().has("--no-irradiance"):return
 resting(material,"east")
 for name in ["study","desk","valley","air","daylight"]:
  if name=="daylight" and "--no-daylight" in OS.get_cmdline_user_args():return
  if name=="air" and "--no-air" in OS.get_cmdline_user_args():return
  if name=="valley" and OS.get_cmdline_user_args().has("--no-valley-light"):return
  var src=FileAccess.open("res://"+name+".irr",FileAccess.READ)
  if not src or src.get_buffer(4).get_string_from_ascii()!="WLT2":return
  var w=src.get_32()
  var h=src.get_32()
  var d=src.get_32()
  if w<8 or h<8 or d<8 or w>384 or h>256 or d>384:return
  var origin=Vector3(src.get_float(),src.get_float(),src.get_float())
  var span=Vector3(src.get_float(),src.get_float(),src.get_float())
  var bias=src.get_float()
  var bytes=src.get_buffer(src.get_length()-src.get_position())
  src.close()
  var plane=w*h*4
  var raw=bytes.decompress(plane*d,FileAccess.COMPRESSION_ZSTD)
  if raw.size()!=plane*d:return
  var layers:Array[Image]=[]
  for index in d:
   layers.append(Image.create_from_data(w,h,false,Image.FORMAT_RGBA8,raw.slice(index*plane,(index+1)*plane)))
  var field=ImageTexture3D.new()
  if field.create(Image.FORMAT_RGBA8,w,h,d,false,layers)!=OK:return
  material.set_shader_parameter(name+"_lux",field)
  material.set_shader_parameter(name+"_origin",origin)
  material.set_shader_parameter(name+"_span",span)
  material.set_shader_parameter(name+"_bias",bias)
  if name=="desk":
   material.set_shader_parameter("traced",true)
   print("Using diffuse light from the study and writing table")
  if name=="valley":
   material.set_shader_parameter("land",true)
   print("Using baked skylight and sun visibility in the valley")
  if name=="air":
   material.set_shader_parameter("air_ready",true)
   print("Using window light along 19 bearings")
  if name=="daylight":
   material.set_shader_parameter("reflected",true)
   print("Using directional window light, reflected sun and first bounce from the grate")


# High-frequency visibility at the feet of furnishings. The materials
# share a single texture per chart. Drop it when the room goes away.
static var beds={}
static func resting(material,key,slot="resting",switch_name="has_rest"):
 if DisplayServer.get_name()=="headless":return
 var flags=OS.get_cmdline_user_args()
 if "--no-irradiance" in flags or "--no-rest" in flags or "--bake" in flags:return
 var texture=beds[key].get_ref() if beds.has(key) else null
 if texture==null:
  var path="res://"+key+".rest"
  if !FileAccess.file_exists(path):return
  var file=FileAccess.open(path,FileAccess.READ)
  if !file or file.get_length()<17 or file.get_buffer(4).get_string_from_ascii()!="RST1":return
  var w=file.get_32()
  var h=file.get_32()
  var size=file.get_32()
  if w<16 or h<16 or w>2048 or h>2048 or size>4*w*h*2:return
  var expected=0
  var width=w
  var height=h
  while true:
   expected+=width*height*4
   if width==1 and height==1:break
   width=maxi(1,width>>1)
   height=maxi(1,height>>1)
  if expected!=size:return
  var packed=file.get_buffer(file.get_length()-file.get_position())
  file.close()
  var values=packed.decompress(expected,FileAccess.COMPRESSION_ZSTD)
  if values.size()!=expected:return
  var field=Image.create_from_data(w,h,true,Image.FORMAT_RGBA8,values)
  if field==null or field.is_empty():return
  texture=ImageTexture.create_from_image(field)
  if texture==null:return
  beds[key]=weakref(texture)
  print("Using ",key," contact field ",w,"x",h)
 material.set_shader_parameter(slot,texture)
 material.set_shader_parameter(switch_name,true)

# Six 3D bricks in a 3 by 2 atlas. Each samples a run of four sun
# positions with its first lane equal to its predecessor's last.
static func sun_position(azimuth,glow,material):
 var portion=clampf((azimuth-130.)/66.,.0,1.)
 var elevation=10.+26.*sin(portion*PI)
 var position=portion*18.
 var index=mini(17,floori(position))
 var tile=floori(float(index)/3.)
 var weights=Vector4.ZERO
 var blend=smoothstep(.0,1.,position-index)
 weights[index%3]=1.-blend
 weights[index%3+1]=blend
 # Interpolate squared radiances, after decoding each sample. Keep
 # the first and last positions continuous with the volume of sunlit air.
 var hour=portion*6.
 var morning=Vector4.ZERO
 var evening=Vector3.ZERO
 for i in 7:
  var energy=1.-smoothstep(.0,1.,absf(hour-i))
  if i<4:morning[i]=energy
  else:evening[i-4]=energy
 material.set_shader_parameter("morning_weights",morning)
 material.set_shader_parameter("evening_weights",evening)
 var bearing=deg_to_rad(azimuth)
 var pitch=deg_to_rad(elevation)
 material.set_shader_parameter("block",Vector2(tile%3,floori(tile/3.)))
 material.set_shader_parameter("weights",weights)
 material.set_shader_parameter("afterglow",glow)
 material.set_shader_parameter("toward_sun",Vector3(sin(bearing)*cos(pitch),sin(pitch),cos(bearing)*cos(pitch)))
 return elevation
