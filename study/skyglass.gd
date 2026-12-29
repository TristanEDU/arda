extends RefCounted
## Two instruments either side of the opening. They are keyed to the same
## values as the Council and have no access to the system clock or network.
const DIALS=["Hours","Weather"]
const CLOCK=["Local time","Morning","Sunset","Midnight"]
const SKY=["Auto","Clear","Mist","Rain"]
const RADIUS=.131
const HIT=.157
const STONE_Z=-5.33
const HEIGHT=1.595
const FWD=Vector3.BACK
var r
var metal
var dark
var bronze
var pin
var positions=[]
var controls=[]
var hands=[]
var state=[-1,-1]
var angles=[.0,.0]
var stamps=[]
var centre
var basis
var last_sky=""
var clicker=AudioStreamPlayer.new()

func build(n):
 r=n.r
 clicker.stream=preload("res://detent.ogg")
 clicker.volume_db=-100.
 r.add_child(clicker)
 dark=r.worked("563c27",.93)
 metal=r.worked("c79652",.52,true)
 pin=r.mat("ffe0a4","",.245,.45)
 bronze=r.worked("967049",.76)
 for i in 2:
  var side=-1. if i==0 else 1.
  basis=Basis(Vector3.UP,-side*.594)
  centre=Vector3(1.31*side,HEIGHT,STONE_Z)+basis.z*.236
  positions.append(Transform3D(basis,centre))
  controls.append(n.add(centre,DIALS[i],["hour_plate","sky_plate"][i],HIT))
  fit(i)
 update(true)

func point(p):
 return centre+basis*p

func part(m,p,s,shape="box",angle=.0):
 var a=r.put(m,point(p),s,shape)
 a.basis=basis*Basis(FWD,angle)*Basis.from_scale(s)
 return a

func roundel(m,p,width,height):
 var a=r.put(m,point(p),Vector3(width,height,width),"rod")
 a.quaternion=Quaternion(Vector3.UP,basis.z)
 return a

func radial(angle,length,z):
 return Vector3(sin(angle)*length,cos(angle)*length,z)

func fit(i):
 # A tapered back buried in the cluster, then an octagonal strap and rings.
 roundel(dark,Vector3(0,0,-.079),.202,.106)
 roundel(bronze,Vector3(0,0,-.058),.243,.044)
 roundel(dark,Vector3(0,0,-.029),.277,.037)
 roundel(metal,Vector3(0,0,-.025),.297,.019)
 roundel(bronze,Vector3(0,0,-.012),.303,.013)
 roundel(metal,Vector3(0,0,-.006),.291,.010)
 roundel(dark,Vector3(0,0,-.0045),.279,.007)
 roundel(pin,Vector3(0,0,-.003),.27,.004)
 var hue=r.mat("1e5559" if i==1 else "7e401e","",.052,.47)
 for j in 40:
  var a=j*TAU/40.
  var large=j%5==0
  part(metal if large else bronze,radial(a,.142,-.002),Vector3(.013 if large else .006,.012,.008),"orb",-a)
  if large:
   part(pin,radial(a,.144,.0005),Vector3(.01,.013,.005),"box",.785-a)
   part(hue,radial(a,.144,.004),Vector3(.006,.008,.004),"orb",-a)
 for s in [-1.,1.]:
  part(dark,Vector3(0,.144*s,-.061),Vector3(.041,.109,.057),"box")
  part(bronze,Vector3(0,.173*s,-.048),Vector3(.039,.096,.024),"box",.785)
  part(metal,Vector3(0,.173*s,-.033),Vector3(.035,.078,.009),"box",.785)
  part(bronze,Vector3(0,.173*s,-.028),Vector3(.071,.043,.013),"orb")
  part(hue,Vector3(0,.173*s,-.021),Vector3(.031,.04,.018),"orb")
 make_face(i)
 # The pointer stops just short of the scene on the enamel.
 var arm=Node3D.new()
 r.add_child(arm)
 arm.transform=Transform3D(basis,centre)
 hands.append(arm)
 blade(arm,dark,Vector3(.0,.019,.006),Vector3(.009,.086,.004))
 blade(arm,pin,Vector3(.0,.024,.008),Vector3(.005,.076,.002))
 blade(arm,metal,Vector3(.0,-.027,.009),Vector3(.012,.012,.004),.785)
 for s in [-1.,1.]:
  blade(arm,pin,Vector3(s*.0058,.054,.008),Vector3(.0048,.023,.003),s*.57)
 roundel(dark,Vector3(.0,.0,.007),.031,.014)
 roundel(metal,Vector3(.0,.0,.016),.024,.005)
 part(hue,Vector3(.0,.0,.02),Vector3(.017,.017,.012),"orb")

func blade(parent,tone,p,d,angle=.0):
 var ob=r.put(tone,p,d)
 ob.reparent(parent,false)
 ob.basis=Basis(FWD,angle)*Basis.from_scale(d)

func make_face(i):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in 72:
  var a=j*TAU/72.
  var b=(j+1)*TAU/72.
  for p in [Vector3.ZERO,radial(a,RADIUS,.0),radial(b,RADIUS,.0)]:
   st.set_normal(FWD)
   st.set_uv(Vector2(.5+p.x/RADIUS*.489,.5-p.y/RADIUS*.489))
   st.add_vertex(p)
 var dial=MeshInstance3D.new()
 dial.transform=Transform3D(basis,centre)
 st.index()
 dial.mesh=st.commit()
 var enamel=ShaderMaterial.new()
 enamel.shader=preload("res://skyglass.gdshader")
 enamel.set_shader_parameter("faces",preload("res://skyglass.png"))
 enamel.set_shader_parameter("which",float(i))
 stamps.append(enamel)
 dial.material_override=enamel
 r.add_child(dial)

func value(i):
 return r.clock_mode if i==0 else r.air.mode

func name_of(i,index):
 var name=CLOCK[index] if i==0 else SKY[index]
 if i==1 and index==0:name+=" ("+r.air.sky_label+")"
 return name

func update(immediate=false):
 if controls.size()!=2:return
 for i in 2:
  var mode=value(i)
  if state[i]!=mode or i==1 and last_sky!=r.air.sky_label:
   state[i]=mode
   if i==1:last_sky=r.air.sky_label
   stamps[i].set_shader_parameter("chosen",Vector2(sin(mode*PI*.5),cos(mode*PI*.5)))
   r.targets[controls[i]][1]=DIALS[i]+"   ·   "+name_of(i,mode)
  var target=-mode*PI*.5
  var theta=angles[i]
  if immediate or r.smoke:theta=target
  else:
   var arc=angle_difference(theta,target)
   if absf(arc)<.002:theta=target
   else:theta+=arc*(1.-exp(-16.*minf(.075,r.get_process_delta_time())))
  if angles[i]!=theta or immediate:
   angles[i]=theta
   hands[i].basis=positions[i].basis*Basis(FWD,theta)

func reachable(index,origin):
 var tr=positions[controls.find(index)]
 var d=origin-tr.origin
 return d.length()<2.86 and tr.basis.z.dot(d.normalized())>.285 and origin.z>STONE_Z+.046

# The column turns towards the open passage. Intersect its actual
# plane first, including for a crouched or off-axis visitor.
func spot(index,pos):
 var i=controls.find(index)
 var inv=positions[i].affine_inverse()
 var axis=inv.basis*r.detail_lens.ray(r.cam,pos,r.get_viewport().get_visible_rect().size)
 var p=inv*r.cam.project_ray_origin(pos)
 if axis.z>=-.001:return Vector2.INF
 p-=axis*(p.z/axis.z)
 return Vector2(p.x,p.y)

func symbol(mark):
 if mark.length()<=.041 or mark.length()>HIT:return -1
 return posmod(roundi(atan2(mark.x,mark.y)*2./PI),4)

func turn(index,reverse,click=null):
 if !reachable(index,r.cam.get_camera_transform().origin):return
 var i=controls.find(index)
 var pick=-1 if click==null or reverse else symbol(spot(index,click))
 if pick<0:pick=posmod(value(i)+(-1 if reverse else 1),4)
 choose(i,pick)

# Brass window dials and the weather glass use the same setting and detent.
func choose(i:int,pick:int):
 if i<0 or i>1 or pick<0 or pick>3 or pick==value(i):return
 if i==0:r.clock_mode=pick
 else:r.air.mode=pick
 r.refresh_options()
 r.mark_changes()
 if !r.smoke and !r.quitting and clicker.volume_db> -90.:clicker.play()
 update()

func cue(index,mouse,selected):
 var i=controls.find(index)
 var pick=-1 if selected or r.walking else symbol(spot(index,mouse))
 var label=r.targets[index][1]
 var next=(value(i)+1)%4
 if pick<0:
  var key="Enter" if selected else ("E" if r.walking else "Click")
  return label+"     •     "+key+"   "+name_of(i,next)+"     •     Shift   Reverse"
 if value(i)==pick:return label+"     •     E   "+name_of(i,next)
 return label+"     •     Click   "+name_of(i,pick)+"     •     E   Next"

func verify(size):
 var good=true
 var hits=0
 var pose=r.travel.landmark(6,size)
 var z=pose[0].z
 for i in 2:
  var index=controls[i]
  var plate=positions[i]
  var side=1. if i==1 else -1.
  for eye in [pose[0],Vector3(.0,1.17,z),Vector3(.497*side,1.63,-4.566),Vector3(.784*side,1.243,-4.75)]:
   r.cam.position=eye
   r.cam.look_at(plate.origin)
   r.cam.force_update_transform()
   if !r.navigator.available(index):good=false
   for tick in range(-1,4):
    var p=radial(tick*PI*.5,.081 if tick>=0 else .0,.0)
    var pixel=r.cam.unproject_position(plate*p)
    var local=spot(index,pixel)
    r.select_object(pixel,size)
    if r.focus!=index or local.distance_to(Vector2(p.x,p.y))>.0001 or tick!=symbol(local):
     print("Missed symbol ",tick," at ",eye," project ",local," chose ",r.focus)
     good=false
    hits+=1
    for exponent in [1.48,4.,6.]:
     r.detail_lens.adjust(exponent,pixel/size)
     r.detail_lens.tick(r.cam,size,1.)
     var mark=spot(index,pixel)
     r.select_object(pixel,size)
     if r.focus!=index or mark.distance_to(Vector2(p.x,p.y))>.0001 or tick!=symbol(mark):
      print("Magnified symbol missed ",tick," at ",eye," by ",mark.distance_to(Vector2(p.x,p.y)))
      good=false
     hits+=1
    r.detail_lens.normal(r.cam)
  # The two sides do not respond to a click through stone.
  for eye in [Vector3(1.31*side,1.64,-6.),Vector3(3.043*side,1.68,-4.792),Vector3(.0,1.64,.48)]:
   r.cam.position=eye
   r.cam.look_at(plate.origin)
   r.cam.force_update_transform()
   if r.navigator.available(index):good=false
 print("Window instruments ",hits," symbol projections and back-face checks ",good)
 return good
