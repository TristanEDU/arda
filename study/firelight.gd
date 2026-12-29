extends RefCounted
# At the hearth the easel screens the moving flame. Sample its two real
# lighting states at this exact pose. Only the room's own viewport exists
# here. The other surfaces in the session belong to the compositor.
var layer
var field
var material
var textures=[]
var levels=[0.,0.]
var last=[0,0]
var pending=false
var failed=false
var stamp=0
var size=Vector2i.ZERO

# Only used on the rendering thread.
var slots=[RID(),RID()]
func dispose():
 var rd=RenderingServer.get_rendering_device()
 for i in 2:
  if rd and slots[i].is_valid():
   rd.free_rid(slots[i])
   slots[i]=RID()

func copy_light(source,extent,k,token,energy,now):
 var rd=RenderingServer.get_rendering_device()
 var texture=RenderingServer.texture_get_rd_texture(source) if rd else RID()
 var target=RID()
 if rd and texture.is_valid() and rd.texture_is_valid(texture):
  var spec=rd.texture_get_format(texture)
  if ((spec.usage_bits & RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT) and
   spec.format==RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM and
   spec.width==extent.x and spec.height==extent.y and spec.depth==1):
   if !slots[k].is_valid():
    var f=RDTextureFormat.new()
    f.width=extent.x
    f.height=extent.y
    f.format=spec.format
    f.usage_bits=RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
    slots[k]=rd.texture_create(f,RDTextureView.new())
   if slots[k].is_valid():
    var origin=Vector3.ZERO
    if rd.texture_copy(texture,slots[k],origin,origin,Vector3(extent.x,extent.y,1),0,0,0,0)==OK:
     target=slots[k]
 received.call_deferred(token,k,energy,now,target)

func received(token,k,energy,now,target):
 if stamp!=token:return
 pending=false
 if !target.is_valid():
  failed=true
  clear()
  return
 if last[k]==0:textures[k].texture_rd_rid=target
 levels[k]=energy
 last[k]=now

func submitted(vp,token,k,energy,now):
 if token!=stamp:return
 var src=vp.get_texture().get_rid()
 RenderingServer.call_on_render_thread(copy_light.bind(src,size,k,token,energy,now))

func show(on):
 if field.visible==on:return
 field.visible=on
 field.get_viewport().disable_3d=on

func clear():
 if !field:return
 stamp+=1
 pending=false
 last=[0,0]
 show(false)
 layer.queue_free()
 field=null
 for tex in textures:
  if tex.texture_rd_rid.is_valid():tex.texture_rd_rid=RID()
 textures.clear()
 material=null
 RenderingServer.call_on_render_thread(dispose)

func install(room,extent):
 size=extent
 field=ColorRect.new()
 field.mouse_filter=Control.MOUSE_FILTER_IGNORE
 field.size=room.get_viewport().get_visible_rect().size
 field.position=Vector2.ZERO
 field.hide()
 layer=CanvasLayer.new()
 layer.layer=18
 layer.add_child(field)
 room.add_child(layer)
 textures=[Texture2DRD.new(),Texture2DRD.new()]
 material=ShaderMaterial.new()
 material.shader=preload("res://firelight.gdshader")
 material.set_shader_parameter("ember",textures[0])
 material.set_shader_parameter("flame",textures[1])
 field.material=material

func settle(room,now,energy):
 if failed:return
 var vp=room.get_viewport()
 var extent=Vector2i(vp.get_window().size)
 if extent!=size:clear()
 # Bound the two four-channel lighting samples to the daily profile.
 # Missing capabilities always leave the live renderer in place.
 if min(extent.x,extent.y)<64 or extent.x*extent.y>5150000:return
 if !field:install(room,extent)
 # Refresh at a natural trough or crest of the simulated fire. Never
 # force the lamp through artificial flashes to get a lighting sample.
 var k=0 if energy<1. else 1
 var need=(!last[k] or now-last[k]>5400) and (energy<.849 or energy>1.156)
 if !pending and need:
  show(false)
  pending=true
  RenderingServer.frame_post_draw.connect(submitted.bind(vp,stamp,k,energy,now),CONNECT_ONE_SHOT)
 elif last[0] and last[1]:
  var fraction=clampf((energy-levels[0])/(levels[1]-levels[0]),.0,1.)
  material.set_shader_parameter("flux",fraction)
  show(true)
