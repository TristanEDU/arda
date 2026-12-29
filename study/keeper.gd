extends RefCounted
## A lamplighter walks from the copper shelter to the eastern landing.
## Distances follow the piecewise chord on which the actual stones sit.
const BRIDGE=preload("res://crossing.gd")
const UP=Vector3.UP
const OUT=Vector3.BACK
const HAND=Vector3(.363,1.412,.243)
const WEST=-12.14
const EAST=12.665
const LENGTH=EAST-WEST
const STRIDE=LENGTH/18.
const LEGS=26.8
const RETURN=39.28
const WATCH=93.17
const RAMP=1.42
var body
var skin
var fabric=ShaderMaterial.new()
var road=Basis(UP,BRIDGE.ROT)
var feet=[Vector3.ZERO,Vector3.ZERO]
var hip=Vector3.ZERO
var lamp=Vector3.ZERO
var ready=false
var masonry

func build(room):
 if "--bake" in OS.get_cmdline_user_args() or "--silver" in OS.get_cmdline_user_args():return
 var file=FileAccess.open_compressed("res://watch.garb",FileAccess.READ,FileAccess.COMPRESSION_ZSTD)
 if !file or file.get_buffer(4).get_string_from_ascii()!="IVY1":
  push_error("Rebuild the bridge keeper with tools/keeper.gd")
  return
 var data=file.get_var(false)
 file.close()
 body=Skeleton3D.new()
 skin=MeshInstance3D.new()
 body.name="BridgeKeeper"
 for label in ["Chest","Hood","LeftHip","RightHip","LeftKnee","RightKnee","LeftBoot","RightBoot","LeftShoulder","RightShoulder","LeftArm","RightArm","Light","Cape"]:
  body.add_bone(label)
 skin.mesh=ArrayMesh.new()
 skin.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 skin.skin=body.create_skin_from_rest_transforms()
 skin.skeleton=NodePath("..")
 fabric.shader=preload("res://keeper.gdshader")
 fabric.set_shader_parameter("cloth",preload("res://evenstar.png"))
 skin.material_override=fabric
 skin.extra_cull_margin=.643
 skin.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 body.add_child(skin)
 room.add_child(body)
 ready=true
 at(12.98,1.,.0)

func ground(x):
 for i in range(1,BRIDGE.POST.size()):
  var end=BRIDGE.POST[i]
  if x>end:continue
  var start=BRIDGE.POST[i-1]
  return .709-.00163*lerpf(start*start,end*end,(x-start)/(end-start))
 return .709-.00163*x*x

func segment(a,b,start,finish):
 var scale=finish.distance_to(start)/a.distance_to(b)
 var axis=Basis(Quaternion(a.direction_to(b),start.direction_to(finish)))
 var basis=axis*Basis.from_scale(Vector3.ONE*scale)
 return Transform3D(basis,start-basis*a)

func around(center,rotation):
 return Transform3D(rotation,center-rotation*center)

func walk(i,phase,speed,x,direction,turn):
 var s=1. if i else -1.
 var z=.095*s
 var f=fposmod(phase+.5*i,1.)
 var air=smoothstep(.568,1.,f)
 var height=sin(PI*clampf((f-.568)/.432,.0,1.))
 # Contact is fixed in road coordinates. Phase follows distance even
 # as the keeper eases to a halt. The two feet pivot in alternation.
 var step_id=floorf(turn*3.)
 var step_u=clampf(2.*(turn*3.-step_id)-i,.0,1.)
 var facing=-(step_id+smoothstep(.0,1.,step_u))*PI/3.
 var swivel=Basis(UP,facing+PI*turn)
 var lift=sin(step_u*PI)
 var pace=swivel*Vector3(STRIDE*(.284-f+air),.0,z+s*.034*lift)
 var ahead=(direction*pace).x
 var dh=ground(x+ahead)-ground(x)
 var slope=atan((ground(x+ahead+.076)-ground(x+ahead-.076))/.152)*cos(facing)
 var flat=Vector3(.0,.096,z)
 var ankle=pace+UP*(.09013+dh+height*.127*speed+.072*lift)
 # Clamp the pelvis before solving either leg. A foot planted on
 # a downslope does not lengthen its thigh to follow the terrain.
 var span=(hip+OUT*z)-ankle
 hip.y=minf(hip.y,ankle.y+sqrt(maxf(.0001,.898*.898-span.x*span.x-span.z*span.z)))
 var tilt=swivel*Basis(OUT,slope-height*(.713-air)*speed*.742)
 body.set_bone_pose(6+i,Transform3D(tilt,ankle-tilt*flat))
 feet[i]=ankle

func knee_pose(i):
 var z=.095 if i else -.095
 var ankle=feet[i]
 var flat=Vector3(.0,.096,z)
 var from=hip+OUT*z
 var axis=from.direction_to(ankle)
 var join=from.lerp(ankle,.5)
 var h=sqrt(maxf(.00000003,.449*.449-from.distance_squared_to(join)))
 var knee=join+OUT.cross(axis).normalized()*h
 var upper=Vector3(.0,.928,z)
 body.set_bone_pose(2+i,segment(upper,upper-UP*.449,from,knee))
 body.set_bone_pose(4+i,segment(flat+UP*.449,flat,knee,ankle))

func arms(i,chest,angle,weight,now):
 var s=1. if i else -1.
 var shoulder=Vector3(.012,1.475,s*.184)
 var elbow=Vector3(.06 if i else -.03,1.19,.24*s)
 var pitch=(.083 if i else .361)*angle*s*weight
 var upper=chest*around(shoulder,Basis(OUT,pitch))
 var cuff=upper*around(elbow,Basis(OUT,.032*cos(now*2.08) if i else -.117*angle))
 body.set_bone_pose(8+i,upper)
 body.set_bone_pose(10+i,cuff)
 if !i:return
 var swing=Basis(OUT,.106*weight*sin(now*4.711)+.043*sin(now*2.69))
 var grip=cuff*HAND
 var torch=Transform3D(swing,grip-swing*HAND)
 body.set_bone_pose(12,torch)
 lamp=torch*(HAND-UP*.256)
 fabric.set_shader_parameter("bulb",lamp)

func travelled(t):
 t=clampf(t,.0,LEGS)
 if t<RAMP:return t*t*.5/RAMP
 if t>LEGS-RAMP:return LEGS-RAMP-.5*pow(LEGS-t,2.)/RAMP
 return t-.5*RAMP

func at(real_time,sun,wind):
 if !ready:return
 var now=fposmod(real_time,WATCH)
 var back=now>=RETURN
 var t=now-RETURN if back else now
 var speed=clampf(minf(t,LEGS-t)/RAMP,.0,1.)
 var path=LENGTH*travelled(t)/(LEGS-RAMP)
 var x=EAST-path if back else WEST+path
 var turn=smoothstep(29.2,32.71,now)+smoothstep(87.46,90.16,now)
 var yaw=-PI*turn
 var direction=Basis(UP,yaw)
 var phase=.284+path/STRIDE
 var tick=TAU*phase
 var cycle=cos(tick)
 var sway=sin(tick+1.47)
 var left=smoothstep(29.2,30.73,now)-smoothstep(30.73,32.71,now)
 var right=smoothstep(87.46,88.92,now)-smoothstep(88.92,90.16,now)
 body.transform=Transform3D(road*direction,BRIDGE.FOOT+road*Vector3(x,ground(x),.073))
 hip=Vector3(.0,.943-(.033+.032*cos(tick*2.))*speed,.027*speed*sin(tick-.41)+.008*sin(now*1.7))
 for i in 2:walk(i,phase,speed,x,direction,turn)
 var angle=.058*sway*speed-.031*sin(now*1.324)
 var chest=Transform3D(Basis(UP,angle)*Basis(OUT,-.037*speed-.027*wind),hip)*Transform3D(Basis.IDENTITY,Vector3(.0,-.928,.0))
 body.set_bone_pose(0,chest)
 var look=.214*sin(now*1.257)-.59*(left+right)
 var head=Basis(UP,look)*Basis(OUT,-.065*wind+.051*cos(2.*tick)*speed)
 body.set_bone_pose(1,chest*around(Vector3(.014,1.556,.0),head))
 var twist=Basis(UP,.137*speed*sin(tick+.31)+.157*wind*cos(now*3.27))
 body.set_bone_pose(13,chest*around(Vector3(.0,1.422,.0),twist*Basis(OUT,-.056*speed-.063*wind)))
 for i in 2:
  knee_pose(i)
  arms(i,chest,cycle,speed,now)
 var heat=.037+2.41*(1.-sun)+.053*(1.-sun)*sin(now*8.3)
 fabric.set_shader_parameter("lantern",heat)
 if masonry:
  var spot=Vector3(x,ground(x),.073)
  var light=spot+direction*lamp
  masonry.set_shader_parameter("torch",Vector4(light.x,light.y,light.z,heat*1.465))
  masonry.set_shader_parameter("shadow_at",spot)
 fabric.set_shader_parameter("gust",.26+.47*speed+wind*.716)
