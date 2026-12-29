extends RefCounted
# The outer side valleys sit a half to a full kilometre past the gallery.
# Recover the bearings of each headwater from the ridge panorama exactly
# once, then let the camera travel independently of the springs.
const EYE=Vector3(0,1.72,-7.17)
const GRAVITY=9.81
var stone=RandomNumberGenerator.new()
var surface=SurfaceTool.new()
var n=0

static func bearing(x):
 var lo=-1.91
 var hi=1.91
 for i in 20:
  var a=(lo+hi)*.5
  var u=.497+a*(.313-.048*smoothstep(.42,1.66,absf(a)))
  if u<x/1921.:lo=a
  else:hi=a
 return (lo+hi)*.5

static func spring(x,y,dist):
 var a=bearing(x)
 var alt=(.428-y/819.)/.94
 return EYE+Vector3(sin(a),tan(alt),-cos(a))*dist

func mark(p,uv,phase,kind,amount,fall,weight):
 surface.set_normal(Vector3.BACK)
 surface.set_color(Color(amount,fall,weight,1.))
 surface.set_uv(uv)
 surface.set_uv2(Vector2(phase,kind))
 surface.add_vertex(p)
 n+=1

func join(row):
 var i=n-row-2
 for index in [i,i+row,i+1,i+1,i+row,i+row+1]:surface.add_index(index)

func drift(where,facing,width,amount,phase,opacity):
 var side=facing.cross(Vector3.UP).normalized()
 var normal=side.cross(facing)
 for q in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,1)]:
  var place=where+(side*(q.x-.5)+normal*(.5-q.y)*.67)*width
  mark(place,q,phase,2.,amount,0.,opacity)
 join(2)

func stream(a,b,width,side,course,seed_value,jet,force,amount):
 # Drop and pitch determine travel time. A thread crossing a lower
 # rock shelf starts another flight with a new horizontal velocity.
 var flight=(sqrt(force*force+2.*GRAVITY*(a.y-b.y))-force)/GRAVITY
 var speed=Vector3(b.x-a.x,0,b.z-a.z)/flight
 var steps=21 if jet==1 else 41
 var cols=3 if jet==1 else 14
 for row in steps+1:
  var progress=row/float(steps)
  var elapsed=flight*progress
  var drop=(force+.5*GRAVITY*elapsed)*elapsed
  var center=a+speed*elapsed+Vector3.DOWN*drop
  for k in cols+1:
   var u=k/float(cols)
   var ripple=sin(6.8*u+seed_value)*.527+sin(17.71*u-seed_value)*.318
   var width_now=width*(.439+1.86*progress*progress+.119*sin(17.4*u+.12*seed_value))
   if jet==3:width_now+=width*(.121+progress*1.31)
   var place=center+side*((u-.5)*width_now+ripple*progress*.084*width)
   place+=course*(.218*ripple*width*progress)
   mark(place,Vector2(u,elapsed),seed_value,float(jet),amount,progress,minf(width*.081,1.))
   if row>0 and k>0:join(cols+1)

func fall(x,y,xx,yy,distance_in,step,width,force,count,spume):
 var a=spring(x,y,distance_in)
 var b=spring(xx,yy,distance_in-step)
 var az=bearing(x)
 var side=Vector3(cos(az),0,sin(az))
 var course=side.cross(Vector3.UP)
 var phase=stone.randf_range(1.,85.)
 var amount=clampf(1.-(distance_in-490.)*.0012,.32,1.)
 if width>3.9:
  stream(a,b,width*1.267,side,course,phase+1.73,3,force*.93,amount)
 stream(a,b,width,side,course,phase,0,force,amount)
 for j in count:
  var pos=((j+stone.randf_range(.12,.88))/count-.5)
  var start=a+side*pos*.496*width+course*width*stone.randf_range(-.117,.284)
  var split=pos*2.32+stone.randf_range(-.372,.452)
  var end=b+side*split*width+course*width*stone.randf_range(-.67,.21)
  stream(start,end,width/count*stone.randf_range(1.6,3.04),side,course,phase+j*4.29+2.62,1,force*stone.randf_range(.47,1.46),amount)
 if spume>0.:
  # The foot disappears in an eddy of rising vapour. Some of the
  # fine spray escapes along the floor of the ravine.
  for i in 14:
   var u=i/14.
   var p=a.lerp(b,u*.37+.631)
   p.y=lerpf(a.y,b.y,.49+u*.485)
   p+=side*stone.randf_range(-.54,.56)*width+course*(.83+stone.randf())*width
   drift(p,(b-EYE).normalized(),width*(1.3+2.57*u),amount,phase+i*5.621,.481+.486*u)
  for i in 14:
   var p=b+side*spume*stone.randf_range(-.577,.582)+course*spume*stone.randf_range(.037,.526)
   p.y+=spume*stone.randf_range(-.103,.311)
   if i>5:
    p+=side*(spume*(1.-float(i-6)/6.))+Vector3.DOWN*(i-6)*.049*spume
   var size=spume*stone.randf_range(.914,1.751)
   drift(p,(b-EYE).normalized(),size,amount,phase+2.34*i,stone.randf_range(.36,1.))

func build(room):
 stone.seed=53861
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 # West. A main leap, a divided tributary, then a much higher thread
 # beyond the spruce wood. The falling sheets point into the gorge.
 fall(177.,304.,216.,520.,567.,25.,15.6,.67,8,53.)
 fall(313.,378.,326.,509.,753.,16.,5.93,1.22,3,25.)
 fall(329.,395.,348.,525.,753.,21.,4.17,1.716,2,23.)
 fall(510.,334.,528.,408.,929.,23.,4.21,.761,2,18.)
 # East. Spray on two shelves breaks the water's fall before it
 # pours over the lower cliff as a second much longer cataract.
 fall(1794.,280.,1746.,340.,697.,29.,9.78,3.13,4,24.)
 fall(1746.,340.,1703.,394.,668.,31.,13.2,3.39,5,31.)
 fall(1703.,394.,1661.,578.,637.,24.,14.68,.83,7,48.)
 fall(1731.,289.,1721.,356.,704.,19.,4.16,.36,2,12.)
 fall(1464.,379.,1429.,511.,866.,15.,6.22,1.67,3,22.)
 fall(1453.,388.,1423.,501.,861.,18.,4.32,.31,2,0.)
 var body=MeshInstance3D.new()
 body.mesh=surface.commit()
 body.name="The mountain springs"
 body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var water=ShaderMaterial.new()
 water.shader=preload("res://torrents.gdshader")
 water.render_priority=-74
 room.air.torrents=water
 body.material_override=water
 room.add_child(body)
