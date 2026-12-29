extends RefCounted
## The kingfisher at the edge of the writing table. The Council sends only
## a count, Quiet or Unknown. There are no message bodies or app names here.
const DESK=Vector3(-.938,1.0503,-.059)
const AIM=DESK+Vector3(.012,.066,.0)
const POSE=-1.864
const PERCH=1.409
const START=Vector3(.862,2.219,-13.587)
const CURVE=[
 [0.,START,Vector3(-.947,-.512,12.618)],
 [.619,Vector3(-.025,2.301,-5.815),Vector3(-1.963,.319,11.668)],
 [.962,Vector3(-.783,2.034,-2.082),Vector3(-1.732,-2.018,9.942)],
 [1.146,Vector3(-1.033,1.805,-.603),Vector3(-.684,-2.093,6.342)],
 [1.273,Vector3(-1.034,1.347,-.062),Vector3(.551,-3.331,1.994)],
 [PERCH,DESK,Vector3(.143,-.171,-.067)]]
const UP=Vector3.UP
const SIDE=Vector3.RIGHT
const AXLE=Vector3(.0,.044,.0)
const IN=1
const LANDED=2
const AWAY=3
const LEAVING=4
var reading=false
var depart_before=0
var root=Node3D.new()
var spine=Node3D.new()
var rustle=AudioStreamPlayer.new()
var coat=ShaderMaterial.new()
var mesh={}
var penumbra=MeshInstance3D.new()
var index=-1
var clock=.0
var waiting=-1
var mode=0
var played=false
var r

func build(nav):
 r=nav.r
 index=nav.add(AIM,"Kingfisher   ·   Notifications","notifications",.093)
 root.visible=false
 root.name="Kingfisher"
 spine.position=AXLE
 root.add_child(spine)
 # Occlusion beneath the breast and individual toes is smaller than the
 # sun shadow texels. This patch touches only the walnut desk.
 penumbra.mesh=PlaneMesh.new()
 penumbra.mesh.size=Vector2(.144,.205)
 penumbra.material_override=ShaderMaterial.new()
 penumbra.material_override.shader=preload("res://perch.gdshader")
 penumbra.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 penumbra.position=DESK
 penumbra.rotation.y=POSE
 penumbra.hide()
 r.add_child(penumbra)
 r.add_child(root)
 rustle.stream=preload("res://plumage.ogg")
 rustle.volume_db=-100.
 r.add_child(rustle)
 coat.shader=preload("res://plumage.gdshader")
 var f=FileAccess.open_compressed("res://kingfisher.plume",FileAccess.READ,FileAccess.COMPRESSION_ZSTD)
 if !f or f.get_buffer(4).get_string_from_ascii()!="ALC1":
  push_error("Rebuild the messenger with tools/feathers.gd")
  return
 var data=f.get_var(false)
 f.close()
 for part in ["chest","head","eyes","tail","feet","left","right"]:
  var record=data[part]
  var model=ArrayMesh.new()
  var shapes=[]
  if record.size()==3:
   model.add_blend_shape("Unfold")
   model.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
   shapes.append(record[2])
  model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,record[1],shapes)
  var piece=MeshInstance3D.new()
  piece.mesh=model
  piece.material_override=coat
  piece.name=part
  if part=="eyes":
   mesh.head.add_child(piece)
   piece.position=record[0]-data.head[0]
  elif part=="feet":
   root.add_child(piece)
   piece.position=record[0]
  else:
   spine.add_child(piece)
   piece.position=record[0]-AXLE
  if record.size()==3:piece.extra_cull_margin=.116
  mesh[part]=piece
 habit(.0)
 clear()

func mix():
 rustle.volume_db=r.sounds[4].volume_db if !r.covered and !r.locked else -100.
 if rustle.volume_db< -90.:rustle.stop()

func target():
 return mode==LANDED and waiting>0

func change(n):
 var was=waiting
 waiting=n
 if waiting==was or mesh.is_empty():return
 if n<0:
  clear()
 elif n==0:
  if mode==LANDED and reading and r.covered and !r.locked:
   mode=LEAVING
   depart_before=Time.get_ticks_msec()+4300
  elif mode==LANDED and allowed():
   mode=AWAY
   clock=.0
   played=false
  else:clear()
 else:
  if was>0:return
  clock=.0
  played=false
  root.visible=true
  if was==0 and mode!=LEAVING and allowed():
   mode=IN
   sail(.0,false)
  else:land()
 if !target() and r.chosen==index:r.chosen=-1
 if !target() and r.focus==index:r.focus=-1

# A book can cover a held frame for minutes. Settle the motion even
# if no more frames will be submitted. Depart only on a prompt return
# to that same room after reading. Never replay an old arrival sound.
func cover(book):
 reading=book
 rustle.stop()
 if mode==IN:land()
 elif mode==AWAY or (mode==LEAVING and !reading):clear()

func reveal():
 reading=false
 if mode!=LEAVING:return
 if allowed() and waiting==0 and Time.get_ticks_msec()<depart_before:
  mode=AWAY
  clock=.0
  played=false
 else:clear()

func allowed():
 return !r.smoke and !r.covered and !r.locked and !r.lectern.enabled and !r.quitting

func clear():
 mode=0
 clock=.0
 penumbra.hide()
 root.hide()
 rustle.stop()

func land():
 mode=LANDED
 clock=.0
 root.show()
 habit(.0)

func point(t):
 if t<=.0:return START
 for i in range(1,CURVE.size()):
  var a=CURVE[i-1]
  var b=CURVE[i]
  if t>b[0]:continue
  var dt=b[0]-a[0]
  var u=(t-a[0])/dt
  var w=1.-u
  return a[1]*w*w*(1.+2.*u)+b[1]*u*u*(1.+2.*w)+(a[2]*w-b[2]*u)*dt*w*u
 return DESK

func blink(t):
 var local=fposmod(t+2.372,6.71)
 var d=minf(absf(local-1.112),absf(local-5.309))
 return .046+.954*smoothstep(.013,.079,d)

func habit(t):
 penumbra.show()
 penumbra.material_override.set_shader_parameter("falloff",1.)
 root.position=DESK
 root.rotation=Vector3(.0,POSE,.0)
 var beat=sin(t*6.41)
 var now=t
 t=fposmod(t,8.71)
 var look=(smoothstep(1.342,1.488,t)-smoothstep(2.156,2.378,t))
 var cock=smoothstep(4.11,4.274,t)-smoothstep(5.501,5.874,t)
 var listen=smoothstep(6.141,6.221,t)-smoothstep(7.634,7.831,t)
 var pitch=-.116+.013*beat-.263*look+.083*cock
 var yaw=.044-.753*cock-.173*look+.487*listen+.071*sin(now*2.342)
 spine.rotation=Vector3(-.031-.027*look+.0043*beat,0.,.0)
 spine.position.y=AXLE.y+.00044*beat-.0032*look
 mesh.head.rotation=Vector3(pitch,yaw,.079*look+.167*listen-.061*cock)
 mesh.eyes.scale.y=blink(now)
 mesh.tail.rotation.x=.076+.027*sin(now*1.33)+.263*(smoothstep(3.69,3.834,t)-smoothstep(3.874,4.17,t))
 mesh.feet.set_blend_shape_value(0,.0)
 for wing in [mesh.left,mesh.right]:
  wing.rotation=Vector3.ZERO
  wing.set_blend_shape_value(0,.0)

# A shallow arc through the centre of the lancet, a dip over the glass
# and one flared beat before landing. The return uses the same clear lane.
func sail(t,outward):
 var flight=PERCH-t if outward else t
 penumbra.visible=flight>1.258
 if penumbra.visible:penumbra.material_override.set_shader_parameter("falloff",smoothstep(1.263,1.409,flight))
 var p=point(flight)
 var aim=point(flight-.012).direction_to(point(flight+.012))
 var up=smoothstep(.0,.196,PERCH-flight)
 var wing=smoothstep(.0,.124,PERCH-flight)
 var align=smoothstep(1.044,PERCH,flight)
 var yaw=lerp_angle(atan2(aim.x,aim.z) if outward else atan2(-aim.x,-aim.z),POSE,align)
 var rise=(-.733+.249*aim.y)*up
 if outward:rise=(-.733-.68*aim.y)*up
 var phase=t*49.21+(.631 if outward else .0)
 var flap=sin(phase)*.672
 var bank=up*(-.138*sin(flight*4.579)+.279*align)
 var crest=sin(phase+.463)
 root.position=p+UP*.012*crest*up*smoothstep(.0,.086,flight)
 root.rotation=Vector3(.0,yaw,bank)
 spine.rotation.x=rise
 spine.position.y=AXLE.y
 mesh.head.rotation=Vector3(-rise-.111+.071*aim.y,.044*(1.-up),.0)
 mesh.eyes.scale.y=1.
 mesh.feet.set_blend_shape_value(0,smoothstep(.027,.236,PERCH-flight))
 mesh.tail.rotation.x=.076-.146*up
 var spread=wing*(.899+.101*sin(phase+.781))
 mesh.left.set_blend_shape_value(0,spread)
 mesh.right.set_blend_shape_value(0,spread)
 # Rotate about the direction of travel. Do not hinge the shoulder
 # upwards into the skull when the breast pitches forward.
 var axis=Vector3.BACK.rotated(SIDE,-rise)
 mesh.left.basis=Basis(axis,flap*wing)
 mesh.right.basis=Basis(axis,-flap*wing)

func update(dt):
 if mode==0:return
 if mode==LEAVING:
  if r.locked or Time.get_ticks_msec()>=depart_before:clear()
  return
 if r.locked or r.covered:
  if mode==IN:land()
  if mode==AWAY:clear()
  return
 clock+=dt
 if mode==LANDED:
  habit(clock)
  return
 if clock>=PERCH:
  if mode==IN:land()
  else:clear()
  return
 if !played and clock>=(.018 if mode==AWAY else .803):
  played=true
  if allowed() and rustle.volume_db> -90.:rustle.play()
 sail(clock,mode==AWAY)
