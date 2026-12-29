extends RefCounted
## The opening and its moulding share an ellipse. Each stone has an inner
## bed, two cut ends and a softened arris, including the underside over the fire.
const SPRING=1.074
const FRONT=-3.902
const STEPS=17
const EDGE=[0.,.011,.023,.085,.187,.357,.5,.643,.813,.915,.977,.989,1.]
const BAND=[0.,.018,.05,.091,.127,.172,.225,.321,.467,.614,.749,.829,.881,.91,.946,.983,1.]
var tool=SurfaceTool.new()
var salt
var rise
var phase
var end
var tint
var index
var key
var errors=0

func fit(room):
 tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in STEPS:
  index=i
  key=i==8
  salt=float(i)*8.317
  rise=.008*cos(salt*1.561)
  phase=(float(i)/STEPS-.5)*PI+.003
  end=(float(i+1)/STEPS-.5)*PI-.003
  tint=Color(.531+.413*sin(salt*3.01),.52+.438*sin(salt*4.31),.5+.4*cos(salt),1.)
  face()
  returns()
 # The ashlar above the haunches follows the back of the ring.
 for s in [-1,1]:
  for j in 16:
   var u=float(j)/16.*PI*.5
   var v=float(j+1)/16.*PI*.5
   var p=Vector3(-3.942,SPRING+.892*cos(u),1.507*sin(u)*s)
   var q=Vector3(-3.942,SPRING+.892*cos(v),1.507*sin(v)*s)
   var a=Vector3(-3.942,2.032,p.z)
   var b=Vector3(-3.942,2.032,q.z)
   panel(p,q,b,a,Vector3.RIGHT)
  panel(Vector3(-3.942,SPRING,1.485*s),Vector3(-3.942,SPRING,1.831*s),Vector3(-3.942,2.032,1.831*s),Vector3(-3.942,2.032,1.485*s),Vector3.RIGHT)
 for s in [-1,1]:
  for i in 4:
   jamb(i,s)
 hearthstones(room)
 var carved=ShaderMaterial.new()
 carved.shader=preload("res://hewn.gdshader")
 carved.set_shader_parameter("limestone",preload("res://medieval_blocks_03.jpg"))
 carved.set_shader_parameter("quarry",preload("res://freestone.png"))
 carved.set_shader_parameter("tooling",preload("res://medieval_blocks_03_normal.jpg"))
 carved.set_shader_parameter("fleck",preload("res://mossy_rock.jpg"))
 carved.set_shader_parameter("cinder",preload("res://char.png"))
 carved.set_shader_parameter("scroll",preload("res://lintel.png"))
 var n=MeshInstance3D.new()
 tool.index()
 n.mesh=tool.commit()
 n.material_override=carved
 room.add_child(n)
 assert(!errors)

func arch(a,b):
 var angle=lerpf(phase,end,a)
 var radial=1.176+.324*b
 var height=.602+.334*b
 return Vector3(0.,SPRING+height*cos(angle),radial*sin(angle))

func profile(a,b):
 var edge=minf(a,1.-a)
 var radial=minf(b,1.-b)
 var cove=.018*smoothstep(.086,.127,radial)-.024*smoothstep(.137,.219,radial)
 var chamfer=-.017*(1.-smoothstep(0.,.057,radial))-.012*(1.-smoothstep(0.,.074,edge))
 var grain=sin(11.*a+15.*b+salt)*sin(8.*a-24.*b+1.197*salt)
 var chip=.023*pow(maxf(0.,grain),3.)*(1.-smoothstep(.017,.25,minf(edge,radial)))
 var mould=(.011 if key else .0)+cove+chamfer-chip+.003*grain
 var p=arch(a,b)
 p.x=FRONT+rise+mould+(.041 if key else .0)
 p.y+=grain*.004
 p.z+=grain*.002
 return p

func front_vertex(a,b):
 var p=profile(a,b)
 var dz=profile(minf(1.,a+.007),b)-profile(maxf(0.,a-.007),b)
 var dy=profile(a,minf(1.,b+.007))-profile(a,maxf(0.,b-.007))
 var normal=dy.cross(dz).normalized()
 var margin=Vector2(minf(a,1.-a)*.202,minf(b,1.-b)*.32)
 return [p,normal,margin,Vector2((index+a)/STEPS,b),tint]

func emit(data):
 tool.set_normal(data[1])
 tool.set_uv(data[2])
 tool.set_uv2(data[3])
 tool.set_color(data[4])
 tool.add_vertex(data[0])

func tri(a,b,c):
 var cross=(b[0]-a[0]).cross(c[0]-a[0])
 if cross.length_squared()<1.e-15:
  errors+=1
  return
 if cross.dot(a[1]+b[1]+c[1])>0:
  emit(a);emit(c);emit(b)
 else:
  emit(a);emit(b);emit(c)

func face():
 var prev=[]
 for b in BAND:
  var row=[]
  for a in EDGE:row.append(front_vertex(a,b))
  if prev.size():
   for i in range(1,EDGE.size()):
    tri(prev[i-1],prev[i],row[i])
    tri(prev[i-1],row[i],row[i-1])
  prev=row

func back(p,t):
 var q=p
 q.x=lerpf(p.x,-4.646,t)
 return q

func panel(a,b,c,d,normal,wear=.48):
 var color=Color(tint.r,tint.g,tint.b,0.)
 var u=Vector2(.086,.026)
 var uv=Vector2(.0,wear)
 var p=[a,normal,u,uv,color]
 var q=[b,normal,u,uv,color]
 var r=[c,normal,u,uv,color]
 var s=[d,normal,u,uv,color]
 tri(p,q,r)
 tri(p,r,s)

func returns():
 for b in [0.,1.]:
  for i in range(1,EDGE.size()):
   var p=profile(EDGE[i-1],b)
   var q=profile(EDGE[i],b)
   var n=Vector3.RIGHT.cross(q-p).normalized()*(1. if !b else -1.)
   panel(p,q,back(q,1.),back(p,1.),n,b)
 for a in [0.,1.]:
  for i in range(1,BAND.size()):
   var p=profile(a,BAND[i-1])
   var q=profile(a,BAND[i])
   var n=Vector3.RIGHT.cross(q-p).normalized()*(1. if a else -1.)
   panel(p,q,back(q,1.),back(p,1.),n,.27)

func jamb(i,s):
 var shift=.011*sin(float(i*8+s))
 tint=Color(.507+shift*32.,.4+.36*cos(i*s+.5),.3,0.)
 var z0=(1.168+shift)*s
 var z1=(1.819+shift)*s
 var x=-3.923+shift
 var y=.252+i*.205
 var he=.201
 var p=Vector3(x,y,z0)
 var q=Vector3(x,y,z1)
 var a=p+Vector3.UP*he
 var b=q+Vector3.UP*he
 panel(p,q,b,a,Vector3.RIGHT)
 panel(p,a,back(a,1.),back(p,1.),Vector3.FORWARD*s,.273)
 panel(q,b,back(b,1.),back(q,1.),Vector3.BACK*s)
 panel(a,b,back(b,1.),back(a,1.),Vector3.UP)
 panel(p,q,back(q,1.),back(p,1.),Vector3.DOWN)

# The ends return at the chimney cheeks. The fuel basket rests on the
# flagstones beside the return, clear of both the lip and its shadow.
func hearthstones(room):
 var sweep=RandomNumberGenerator.new()
 sweep.seed=7049
 var seams=[-1.862,-1.486,-1.133,-.866,-.494,-.174,.169,.503,.883,1.127,1.499,1.861]
 # The old slab rises to the paving inside the grate. Behind the
 # narrow joints is a bed of lime and semicircular traces from the rake.
 var bed=room.mat("44392f","medieval_blocks_03")
 room.put(bed,Vector3(-3.837,.122,0.),Vector3(.127,.238,3.7))
 room.put(bed,Vector3(-3.73,.111,0.),Vector3(.219,.217,2.239))
 var prev_x=-4.
 var prev_h=.24
 for j in range(1,seams.size()):
  var z0=seams[j-1]+.0034
  var z1=seams[j]-.0034
  var middle=(z0+z1)*.5
  var x=(-3.763 if abs(middle)>1.13 else -3.571)+.011*sin(j*1.233)
  var h=.251+.008*cos(j*3.786)
  # An old lime joint, raked back several millimetres from the cracked
  # faces, follows the worn edge. Avoid a slot straight through the step.
  if j>1:
   var edge_x=minf(x,prev_x)-.027-.005*cos(j*1.318)
   var top=minf(h,prev_h)-.011-.002*cos(j*4.14)
   var last_a=Vector3(edge_x-.006,.002,z0-.043)
   var last_b=last_a+Vector3.BACK*.079
   tint=Color(.14,.2,.39,0.)
   for f in [.129,.309,.472,.773,.905,.951,.988,1.]:
    var edge=edge_x+.003*cos(j+f*36.)-.023*smoothstep(.903,1.,f)
    var a=Vector3(edge,top*f,z0-.043)
    var b=a+Vector3.BACK*.079
    var n=Vector3.RIGHT.lerp(Vector3.UP,smoothstep(.88,1.,f)).normalized()
    panel(last_a,last_b,b,a,n,.017)
    last_a=a
    last_b=b
   for t in range(1,9):
    var t1=top-.003*cos(j+float(t)*2.854)
    var a=Vector3(lerpf(edge_x-.023,-3.917,t*.125),t1,z0-.043)
    var b=a+Vector3.BACK*.079
    panel(last_a,last_b,b,a,Vector3.UP,.017)
    last_a=a
    last_b=b
  prev_h=h
  prev_x=x
  var rim=[Vector2(-3.923,z0),Vector2(x-.042,z0),Vector2(x-.016,z0+.007),Vector2(x,z0+.018),
   Vector2(x+.004,.67*z0+.33*z1),Vector2(x-.007,.3*z0+.7*z1),Vector2(x,z1-.023),
   Vector2(x-.016,z1-.005),Vector2(x-.031,z1),Vector2(-3.923,z1)]
  var centre=Vector2((x-3.923)*.5,middle)
  tint=Color(.56+.139*sin(j),.34+.22*cos(j*4.),.45+.31*sin(j+3.19),0.)
  var last=[]
  for row in [[-.009,.941],[.026,.997],[h-.113,1.],[h-.044,1.],[h-.016,.992],[h,.974]]:
   var course=[]
   for i in rim.size():
    var offset=centre.lerp(rim[i],row[1]+.011*cos(j*5.+i*3.7+row[0]*17.))
    var nick=.021*pow(maxf(.0,cos(2.71*j+4.891*i)),3.)
    var lip=smoothstep(.15,.238,row[0])
    var point=Vector3(offset.x,row[0]+.0032*sin(7.*j+3.725*i),offset.y)
    if i in [2,3,4,5,6,7]:
     point.x-=nick*(1.-lip*.58)+.0062*sin(42.61*row[0]+2.419*i+j*.713)
     point.y-=nick*lip
    if i in [1,2,3,6,7,8]:
     var cut=pow(maxf(.0,sin(11.*j+float(i)*1.413+row[0]*31.)),3.)
     point.x-=.015*cut
     point.z+=.008*cut*(1. if i<6 else -1.)
     point.y-=.013*cut*lip
    course.append(point)
   if last.size():
    for i in course.size():
     var k=(i+1)%course.size()
     var n=(course[k]-course[i]).cross(course[i]-last[i]).normalized()
     panel(last[i],last[k],course[k],course[i],-n,.51)
   last=course
  for i in last.size():
   var k=(i+1)%last.size()
   var a=last[i]
   var b=last[k]
   var mid=Vector3(centre.x,h-.001,centre.y)
   var uv=Vector2(.095,.056)
   var wear=Vector2(.04,.41)
   tri([a,Vector3.UP,uv,wear,tint],[b,Vector3.UP,uv,wear,tint],[mid,Vector3.UP,uv,wear,tint])
   if absf(middle)>.99:continue
   # Actual chips on the cut fan, including the slight cross-fall of each
   # stone. A swept patch remains by the kettle at the front of the step.
   for m in (12 if i in [9,0,8] else 5):
    var f=sweep.randf()
    var o=a.lerp(b,sweep.randf()).lerp(mid,f*f*.89)
    if o.x< -3.827 or (o.z>.19 and o.x> -3.744 and sweep.randf()<.77):continue
    var length=.002+.022*pow(sweep.randf(),3.3)
    var size=Vector3(length,.63*length,length*2.11)
    var basis=Basis(Vector3.UP,5.*sweep.randf())
    var peak=o+Vector3(.12*length,size.y,.271*length)
    var grit=sweep.randf()
    var tone=Color(grit,grit,grit,.228 if m%3 else .365)
    var bottom=[]
    for c in 5:
     var turn=TAU*(c+sweep.randf_range(-.213,.213))*.2
     bottom.append(o+basis*(Vector3(.65*cos(turn),-.28,.63*sin(turn))*size))
    for c in 5:
     var p=bottom[c]
     var q=bottom[(c+1)%5]
     var n=(q-peak).cross(p-peak).normalized()
     if n.y<0.:n=-n
     tri([p,n,uv,wear,tone],[q,n,uv,wear,tone],[peak,n,uv,wear,tone])

 # Clusters swept into the hollows by the grate. Keep individual
 # large pieces and taper to dust instead of spreading an even layer.
 for pile in 11:
  var centre=Vector3(-3.506,.002,lerpf(-1.421,.986,sweep.randf()))
  var extent=sweep.randf_range(.059,.216)
  for j in 29:
   var u=pow(sweep.randf(),2.)
   var p=centre+Vector3(u*extent,sweep.randf()*.001,(sweep.randf()-.5)*(extent+.17))
   var rad=.0021+sweep.randf_range(.008,.021)*pow(1.-u,4.)*pow(sweep.randf(),2.)
   if pile==2 and j<3:
    p=Vector3(-3.197+.035*j,.0025,.477-.043*j)
    rad=.024 if j==1 else .012
   var roll=sweep.randf_range(.0,TAU)
   var base=[]
   var tone=Color(sweep.randf(),sweep.randf(),.411,.228 if j%4 else .365)
   for i in 6:
    var s=i*TAU/6.+sweep.randf_range(-.196,.196)
    var d=Vector3(.84*cos(s),-.091,1.64*sin(s))*rad
    if pile==2 and j<3:d.z*=2.27
    base.append(p+d.rotated(Vector3.UP,roll))
   var tip=p+Vector3(.37,sweep.randf_range(.45,1.024),.26)*rad
   for i in 6:
    var a=base[i]
    var b=base[(i+1)%6]
    var n=(b-tip).cross(a-tip).normalized()
    var uv=Vector2(.095,.056)
    var wear=Vector2(.04,.41)
    tri([a,n,uv,wear,tone],[b,n,uv,wear,tone],[tip,n,uv,wear,tone])
