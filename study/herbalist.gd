extends RefCounted
## What was gathered for tea. The fading stems drawn out in autumn are
## still in the blue jar. One sheaf is drying upside down on the hook.
var plant=SurfaceTool.new()
var fibre=RandomNumberGenerator.new()
var garden
const VESSEL=Vector3(-3.991,2.626,.783)
const TIE=Vector3(-3.65,1.786,1.867)
const HERB=Color("93804b")
const CUT=Color("d2ae6c")
const REED=Color("776036")
const RUSSET=Color("94582d")
const LINEN=Color("bd9059")

func lay(p,n,tint):
 plant.set_normal(n)
 plant.set_color(tint)
 plant.add_vertex(p)

func rod(a,b,ra,rb,colour,sides=4):
 var along=a.direction_to(b)
 var u=along.cross(Vector3.LEFT if absf(along.x)<.81 else Vector3.FORWARD).normalized()
 if u.length_squared()<.51:return
 var v=along.cross(u)
 var prior=u
 for i in range(1,sides+1):
  var t=float(i)*TAU/sides
  var edge=u*cos(t)+v*sin(t)
  var old=a+prior*ra
  var point=a+edge*ra
  var end=b+edge*rb
  var back=b+prior*rb
  lay(old,prior,colour)
  lay(back,prior,colour)
  lay(point,edge,colour)
  lay(back,prior,colour)
  lay(end,edge,colour)
  lay(point,edge,colour)
  prior=edge

func seed_case(at,rad,colour):
 var y=Vector3.UP*rad*1.28
 var a=Vector3.RIGHT*rad
 for i in 4:
  var b=a.rotated(Vector3.UP,.5*PI)
  for sign_y in [-1,1]:
   var n=(y*sign_y+a+b).normalized()
   for p in [a,y*sign_y,b]:lay(at+p,n,colour)
  a=b

func flower(head,length,thistle):
 # Small umbels grown away from the crossing of the last fork.
 var base=head-length
 var dir=length.normalized()
 var u=dir.cross(Vector3.RIGHT).normalized()
 var v=dir.cross(u)
 var basket=HERB.lerp(REED,fibre.randf())
 for b in 7:
  var a=b*2.39996
  var edge=(u*cos(a)+v*sin(a))*sqrt((b+.04)/7.)
  var out=head+edge*fibre.randf_range(.026,.051)-length*(b*.034)
  rod(base,out,.0016,.00078,basket,3)
  var tone=(Color("924d38") if thistle else Color("fce2ae")).lerp(HERB,fibre.randf_range(.03,.76))
  for c in 4:
   var turn=c*2.4+b
   var p=out+(u*cos(turn)+v*sin(turn))*.0068+dir*fibre.randf_range(.0,.0081)
   rod(out,p,.00088,.0005,basket,3)
   seed_case(p,fibre.randf_range(.0033,.0074),tone)

func spray(base,height,spread,up,count):
 for i in count:
  var angle=i*2.4
  var out=Vector3(sin(angle)*.42,.0,cos(angle))*spread*sqrt((i+.32)/count)
  var neck=Vector3(cos(3.74*i),0,sin(3.74*i))*fibre.randf_range(.001,.019)
  var rise=height*fibre.randf_range(.599,1.17)
  var bend=fibre.randf_range(-.093,.077)
  var tint=HERB.lerp(REED,fibre.randf())
  var last=base+neck
  var heel=last-up*fibre.randf_range(.086,.137)
  rod(heel,last,.0024,.0021,tint)
  var offset=up*fibre.randf_range(.019,.054)
  for node in 6:
   var t=(node+1)/6.
   var reach=out*t*t*(1.62-.62*t)
   var bow=Vector3(sin(i*7.)*.21,0.,cos(i*7.))*sin(t*PI)*bend
   var point=base+neck+up*rise*t+reach+bow
   var direction=last.direction_to(point)
   rod(last,point,.00218-t*.00079,.00183-t*.00092,tint)
   if node in [1,2,3,4]:
    var a=i*.56+node*2.46
    var ray=Vector3(.781*cos(a),.0,sin(a))
    var arm=ray*fibre.randf_range(.007,.022)
    rod(last,last+arm,.0011,.00068,REED,3)
    var n=Vector3(1.,.31*fibre.randf(),.4*cos(i*4.))
    if node==3 and i%3==1:
     var tip=point+arm*1.47+up*.058
     rod(last+arm,tip,.00113,.00081,tint,3)
     seed_case(tip,.0067,RUSSET)
    var blade=ray*.67+up*fibre.randf_range(-.15,1.04)+Vector3(.178,0.,0.)
    garden.leaf(last+arm,blade,n,fibre.randf_range(.044,.095),fibre.randi_range(21,24),.12,.49)
   if node==5:
    var tip=point+direction*offset.length()
    if i%4!=2:flower(tip,tip-point,i%5==0)
    else:
     for j in 9:
      var flick=Vector3(cos(j*2.4),0.,sin(j*2.4))
      var a=point+direction*j*.0099
      var b=a+direction*.011+flick*.007
      rod(a,b,.00099,.0007,tint,3)
      seed_case(b,.0056,RUSSET.lerp(CUT,j*.097))
     rod(point,point+direction*.092,.0015,.0003,REED)
   last=point

func strand(points,salt,wide):
 var phase=.0
 for j in range(1,points.size()):
  var a=points[j-1]
  var b=points[j]
  rod(a,b,wide,wide*.86,REED)
  wide*=.961
  var count=maxi(1,roundi(b.distance_to(a)/.048))
  for i in count:
   var p=a.lerp(b,(i+.25)/count)
   var sign_z=-1 if cos(phase)<0. else 1
   phase+=2.601
   var leaf=Vector3(.039*fibre.randf(),.032*cos(phase*.46),.043*sign_z)
   rod(p,p+leaf,.0024,.001,HERB,3)
   var axis=Vector3(.19*cos(phase),-.857+.15*sin(phase+salt),sign_z*fibre.randf_range(.124,1.194))
   var n=Vector3(1.,.32*sin(phase),fibre.randf_range(-.991,.816))
   var size=fibre.randf_range(.081,.171)*(.48+wide*92.)
   garden.leaf(p+leaf,axis,n,size,fibre.randi_range(0,3),.16,fibre.randf_range(.52,.93))

func twist():
 var last=TIE+Vector3.RIGHT*.027
 for j in range(1,63):
  var t=j*.556
  var p=TIE+Vector3(cos(t)*.027,-.00037*j,sin(t)*.027)
  rod(last,p,.00266,.00234,LINEN)
  last=p
 for s in [-1.,1.]:
  last=TIE+Vector3.RIGHT*.027
  for j in range(1,15):
   var t=j*TAU/14.
   var p=TIE+Vector3(.027+.039*sin(t),-.009+.027*sin(t)*cos(t),s*.041*(1.-cos(t)))
   rod(last,p,.00196,.00196,LINEN)
   last=p
  var tail=TIE+Vector3(.038,-.084,.034*s)
  rod(last,tail,.002,.0017,LINEN)
  rod(tail,tail+Vector3(-.007,-.051,s*.017),.0017,.0016,LINEN)

func gather(room):
 garden=room.botany
 var saved=garden.rng.state
 fibre.seed=5788
 garden.rng.seed=91635
 plant.begin(Mesh.PRIMITIVE_TRIANGLES)
 spray(VESSEL,.431,.351,Vector3.UP,21)
 var tied=SurfaceTool.new()
 var upright=plant
 plant=tied
 plant.begin(Mesh.PRIMITIVE_TRIANGLES)
 spray(TIE,.524,.124,Vector3.DOWN,20)
 twist()
 var clasp=room.worked("503d30",.82)
 var p=Vector3(-3.876,2.024,TIE.z)
 room.beam(clasp,p,p+Vector3.RIGHT*.228,.016)
 var neck=p+Vector3.RIGHT*.228
 room.beam(clasp,neck,neck+Vector3.DOWN*.035,.018)
 room.beam(clasp,neck+Vector3.DOWN*.035,neck+Vector3(.025,-.027,0.),.015)
 var loop=neck+Vector3(.009,-.031,0.)
 for s in [-1.,1.]:
  rod(loop,TIE+Vector3(.0,-.005,s*.022),.0026,.0024,LINEN)

 strand([Vector3(-4.496,3.6,1.87),Vector3(-4.087,3.354,1.867),
  Vector3(-3.943,3.206,1.82),Vector3(-3.902,2.944,1.882),
  Vector3(-4.024,2.69,1.947),Vector3(-3.928,2.341,2.042),
  Vector3(-3.717,2.253,2.11),Vector3(-3.759,2.021,2.138),
  Vector3(-3.921,1.73,2.124),Vector3(-3.918,1.482,2.195)],1.,.009)
 strand([Vector3(-3.943,3.206,1.82),Vector3(-3.952,3.147,1.587),
  Vector3(-3.979,3.119,1.268),Vector3(-4.035,2.999,1.127),
  Vector3(-4.042,2.934,.882),Vector3(-4.033,2.953,.423)],2.,.0063)
 strand([Vector3(-3.928,2.341,2.042),Vector3(-3.744,2.353,1.934),
  Vector3(-3.669,2.273,1.733),Vector3(-3.719,2.141,1.583)],3.,.0048)
 plant=SurfaceTool.new()
 plant.begin(Mesh.PRIMITIVE_TRIANGLES)
 potting(room)
 var mat=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.roughness=.91
 for bunch in [upright,tied,plant]:
  var sprigs=MeshInstance3D.new()
  bunch.index()
  sprigs.mesh=bunch.commit()
  sprigs.material_override=mat
  room.add_child(sprigs)
 garden.rng.state=saved

# The old brass pot used here has a lid. A rolled copper rim, two
# battered bands and the inner return leave room for roots and compost.
var copper=SurfaceTool.new()
const PAN=Vector3(-3.108,.002,-2.33)
const PROFILE=[
 [.001,.0,.38],[.153,.0,.41],[.16,.004,.68],[.16,.012,.71],[.156,.018,.47],
 [.167,.027,.49],[.177,.071,.59],[.179,.097,.57],[.18,.177,.56],
 [.177,.227,.53],[.18,.231,.91],[.182,.238,1.],[.178,.244,.78],
 [.178,.25,.47],[.174,.293,.46],[.166,.313,.44],[.171,.324,.75],
 [.179,.327,.95],[.18,.333,1.],[.176,.338,.92],[.168,.338,.64],
 [.16,.331,.48],[.16,.311,.25],[.154,.243,.19]]

func vessel(p,row,angle,scale,bump):
 var x=cos(angle)
 var z=sin(angle)
 var a=PROFILE[row]
 var s=PROFILE[maxi(0,row-1)]
 var t=PROFILE[mini(PROFILE.size()-1,row+1)]
 var normal=Vector3((t[1]-s[1])*x,s[0]-t[0],(t[1]-s[1])*z).normalized()
 var relief=.003*sin(5.*angle+bump)+.0026*cos(8.*angle+1.45*bump)
 var radius=a[0]*(1.+relief*3.2)
 var h=a[1]+a[1]*relief
 var tone=a[2]*(.95+.126*cos(angle*3.-bump))
 copper.set_normal(normal)
 copper.set_color(Color(tone,tone*.874,tone*.835))
 copper.add_vertex(p+Vector3(x*radius,h,z*radius)*scale)

func planter(room,p,scale,seed_value,compost,hardware):
 var divisions=46
 for i in divisions:
  var a=TAU*i/divisions
  var b=TAU*(i+1)/divisions
  for j in range(1,PROFILE.size()):
   vessel(p,j-1,a,scale,seed_value)
   vessel(p,j-1,b,scale,seed_value)
   vessel(p,j,a,scale,seed_value)
   vessel(p,j,a,scale,seed_value)
   vessel(p,j-1,b,scale,seed_value)
   vessel(p,j,b,scale,seed_value)
 room.put(compost,p+Vector3.UP*.268*scale,Vector3(.327,.061,.327)*scale,"rod")
 for side in [-1.,1.]:
  var along=Vector3(cos(seed_value),0.,sin(seed_value))*side
  var eye=p+(along*.176+Vector3.UP*.244)*scale
  room.put(hardware,eye,Vector3.ONE*.033*scale,"orb")
  var ring=room.put(hardware,eye+(along*.011+Vector3.DOWN*.044)*scale,Vector3.ONE*.053*scale,"ring")
  ring.quaternion=Quaternion(Vector3.UP,along)
 for i in 61:
  var t=i*2.4
  var speck=Vector3(sin(t),0.,cos(t))*fibre.randf_range(.016,.142)
  seed_case(p+(speck+Vector3.UP*.297)*scale,fibre.randf_range(.004,.016),Color("4e3826").lerp(Color("1b1611"),fibre.randf()))

func hips(p,branch):
 var n=branch.normalized()
 var lean=Vector3.UP*-.028
 var stem=p+n*.019
 rod(p,stem,.0017,.00138,REED)
 for i in 5:
  var a=PI*.76*i
  var tip=Vector3(.023*cos(a),.017*(i*.41-.61),.023*sin(a))
  var at=stem+tip+lean
  rod(stem,at,.00147,.00107,REED)
  seed_case(at,.0094,Color("b43117").lerp(Color("84201a"),fibre.randf()))
  seed_case(at+Vector3.DOWN*.011,.0037,Color("402416"))

func hawthorn():
 # The stems are bare below the old growth. A few sprays of red fruit
 # stay where the evening light falls from the right-hand arch.
 var bark=Color("5f4327")
 var foot=PAN+Vector3.UP*.292
 for i in 9:
  var az=i*2.4
  var s=Vector3(cos(az),0.,sin(az))
  var dir=Vector3(-s.z,.0,s.x)
  var height=.758-.042*i+fibre.randf_range(-.068,.043)
  var width=.061+.033*i
  var old=foot+s*.064
  var radius=fibre.randf_range(.0048,.0092)
  for j in range(1,8):
   var u=j/7.
   var center=foot+s*(.066+width*pow(u,1.29))+dir*sin(u*4.1+az)*.046*u+Vector3.UP*(height*u*(1.24-.24*u))
   var thickness=radius*(1.-.109*j)
   var axis=old.direction_to(center)
   rod(old,center,radius*(1.-.109*(j-1)),thickness,bark,6)
   old=center
   if j<3:continue
   var side=-1. if (i+j)%2 else 1.
   var start=center
   var along=(axis*.41+dir*side+s*fibre.randf_range(-.666,.946)).normalized()
   for k in range(1,5):
    var length=fibre.randf_range(.029,.056)
    var point=start+(along+Vector3.UP*(.11+k*.083))*length
    rod(start,point,.0031-.00044*(k-1),.0031-.00044*k,REED)
    start=point
    if k==4 and (i+2*j)%3==1:
     hips(point,along)
     continue
    if fibre.randf()<.315:continue
    var arm=Vector3(sin(az+j),.25,fibre.randf()*.66)*(1 if k%2 else -1)
    var leaf_direction=along+arm+Vector3.UP*fibre.randf_range(-1.52,.325)
    var stem=point+leaf_direction.normalized()*.011
    rod(point,stem,.00105,.00081,REED,3)
    var leaf_size=fibre.randf_range(.034,.066)
    var n=Vector3(1.,fibre.randf_range(-.52,1.),cos(float(i)*k))
    var hue=[9,11,11,12,14,15,16,17,19][fibre.randi_range(0,8)]
    garden.leaf(stem,leaf_direction,n,leaf_size,hue,.09,fibre.randf_range(.198,.478))
  if i%3!=1:hips(old,s)
 for i in 24:
  var t=fibre.randf()*TAU
  var xz=Vector3(sin(t),0.,cos(t))
  var p=Vector3(PAN.x,.0051,PAN.z)+xz*fibre.randf_range(.203,.538)
  garden.leaf(p,Vector3(cos(i),0.,sin(i)),Vector3.UP,fibre.randf_range(.042,.085),fibre.randi_range(14,16),.0,.668)
  if i<8:seed_case(p+Vector3.UP*.006,.008,Color("9f2916"))

func potting(room):
 copper.begin(Mesh.PRIMITIVE_TRIANGLES)
 var soil=room.mat("423225","mossy_rock")
 var hardware=room.worked("765644",.84)
 planter(room,PAN,1.,1.3,soil,hardware)
 planter(room,Vector3(-3.244,.604,-5.399),1.126,.883,soil,hardware)
 planter(room,Vector3(3.244,.604,-5.399),.922,1.21,soil,hardware)
 var pots=MeshInstance3D.new()
 copper.index()
 pots.mesh=copper.commit()
 pots.material_override=room.worked("dd9e5d",.79,true)
 pots.name="Copper planters"
 room.add_child(pots)
 hawthorn()
