extends RefCounted
# The lintel, door leaf, joint and ironwork share a curved section.
# Local x is horizontal in the building. One unit is a metre.
const WIDTH=1.277
const SPRING=2.76
const RISE=1.934
const TOP=SPRING+RISE
const FRONT=5.213
var r
var ashlar
var weather
var charcoal
var gilding
var glass
var studs
var panel
var timber
var iron

func fit(room):
 r=room
 ashlar=r.mat("c3b299","medieval_blocks_03")
 weather=r.mat("968269","medieval_blocks_03")
 charcoal=r.mat("423029","medieval_blocks_03",0.,.29)
 iron=r.worked("524c47",.612)
 timber=r.mat("674233","wood_table_001")
 gilding=r.worked("bf8957",.595)
 studs=r.worked("e9b875",.763)
 panel=ShaderMaterial.new()
 panel.shader=preload("res://gate.gdshader")
 panel.set_shader_parameter("carving",preload("res://gate.png"))
 panel.set_shader_parameter("pores",preload("res://wood_table_001_normal.jpg"))
 glass=r.mat("53777a","",.165,.29)
 r.put(timber,Vector3(0,2.397,5.363),Vector3(.081,4.67,.187))
 for side in [-1,1]:
  door(side)
  casing(side)
  for j in [[.414,.67],[1.898,.482],[2.464,.391]]:
   hinge(side,j[0],j[1])
  pull(side)
  sconce(side)

func edge(side,t,dist,z):
 var tangent=Vector2(-2.*WIDTH*t,RISE).normalized()
 var normal=Vector2(tangent.y,-tangent.x)
 var shift=normal*dist
 return Vector3(side*(WIDTH*(1.-t*t)+shift.x),SPRING+t*RISE+shift.y,z)

func door(side):
 var xcount=56 if !r.cinema else 148
 var ycount=xcount*3
 var g=SurfaceTool.new()
 g.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in range(xcount+1):
  var x=lerpf(.006,WIDTH,i/float(xcount))
  var peak=SPRING+RISE*sqrt(maxf(0.,1.-x/WIDTH))
  for j in range(ycount+1):
   var y=lerpf(.083,peak,j/float(ycount))
   var z=FRONT+.011*cos(x*16.+.531*side)*sin(y*1.38)+.003*cos(y*4.+side)
   g.set_normal(Vector3.FORWARD)
   g.set_uv(Vector2(.5-side*x/(2.*WIDTH),(TOP-y)/(TOP-.083)))
   g.add_vertex(Vector3(x*side,y,z))
   if j>0 and i>0:
    var m=i*(ycount+1)+j
    for v in [m-ycount-2,m-1,m,m,m-ycount-1,m-ycount-2] if side>0 else [m-1,m-ycount-2,m,m-ycount-1,m,m-ycount-2]:
     g.add_index(v)
 var leaf=MeshInstance3D.new()
 leaf.mesh=g.commit()
 leaf.material_override=panel
 r.add_child(leaf)
 # A deep rebate below each door, a visible edge, and a brass weather strip.
 for x in [.013,WIDTH-.008]:
  var height=SPRING+RISE*sqrt(1.-x/WIDTH)
  r.put(timber,Vector3(side*x,(height+.083)*.5,5.273),Vector3(.018,height-.083,.127))
 for band in [[.111,.064,iron],[.153,.014,gilding],[.221,.009,charcoal]]:
  r.put(band[2],Vector3(side*WIDTH*.5,band[0],5.166),Vector3(WIDTH-.027,band[1],.047))
 for i in 13:
  var x=side*(.075+.093*i)
  r.put(studs if i%3==0 else iron,Vector3(x,.111,5.141),Vector3(.024,.024,.013),"orb")
 var bar=Vector3(side*.019,1.42,5.17)
 r.put(timber,bar,Vector3(.029,2.74,.048))
 r.put(gilding,bar+Vector3.FORWARD*.026,Vector3(.005,2.74,.004))

func casing(side):
 var rng=RandomNumberGenerator.new()
 rng.seed=514+side
 for i in 9:
  var thick=.277+.018*cos(i*1.4)
  var p=Vector3(side*(WIDTH+.154),SPRING*(i+.5)/9.,5.247)
  r.put(ashlar if i%3 else weather,p,Vector3(thick,SPRING/9.-.005,.469+rng.randf_range(-.022,.032)))
 for course in [[-.012,.075,5.167,timber],[.042,.065,5.062,weather],[.091,.035,5.052,ashlar],[.198,.109,5.028,ashlar],[.298,.051,5.062,weather],[.354,.042,5.082,ashlar]]:
  r.put(course[3],Vector3(side*(WIDTH+course[0]),SPRING*.5,course[2]),Vector3(course[1],SPRING,course[1]),"rod")
  var prev=edge(side,0.,course[0],course[2])
  for i in range(1,24):
   var p=edge(side,i/23.,course[0],course[2])
   r.beam(course[3],prev.lerp(p,-.087),p.lerp(prev,-.087),course[1])
   prev=p
  var tip=Vector3(0.,TOP+course[0]*1.24,course[2])
  if prev.distance_to(tip)>.01:r.beam(course[3],prev,tip,course[1])
 for i in 17:
  var a=edge(side,i/17.,.167,5.291)
  var b=edge(side,(i+1)/17.,.167,5.291)
  var stone=r.put(ashlar if i%3 else weather,a.lerp(b,.5),Vector3(.339,a.distance_to(b)+.002,.44+rng.randf_range(-.022,.022)))
  stone.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
  var trim=edge(side,(i+.5)/17.,.204,4.974)
  r.put(weather,trim,Vector3(.071,.072,.047),"orb")
 for sign_y in [0,1]:
  var base=Vector3(side*1.459,.113 if !sign_y else SPRING-.164,5.138)
  for j in [[0.,.38,.134],[.094,.444,.055],[.146,.39,.043],[.194,.345,.028]]:
   r.put(ashlar if j[1]<.41 else weather,base+Vector3.UP*j[0],Vector3(j[1],j[2],.417))
 # Title stone and its three interlocked flutes.
 for j in range(5):
  var x=side*(.019+j*.042)
  var pos=Vector3(x,TOP+.087-j*.016,5.285)
  r.put(weather,pos,Vector3(.059,.462-.011*j,.406))
  r.put(ashlar,pos+Vector3.FORWARD*.211,Vector3(.039,.455-.024*j,.046),"rod")
 if side<0:return
 var center=Vector3(0.,TOP+.067,5.014)
 r.put(ashlar,center,Vector3(.347,.347,.168),"rod").rotation.x=PI*.5
 r.put(gilding,center+Vector3.FORWARD*.091,Vector3.ONE*.151,"ring").rotation.x=PI*.5
 for j in 8:
  var ang=PI*j/4.
  var pos=center+Vector3.FORWARD*.092
  r.beam(studs,pos,pos+Vector3(cos(ang),sin(ang),0)*(.124 if !(j%2) else .097),.022)
 r.put(glass,center+Vector3.FORWARD*.111,Vector3(.056,.056,.033),"orb")

func hinge(side,y,length):
 var p=Vector3(side*1.232,y,5.149)
 var inwards=Vector3(-side,0.,0.)
 r.put(iron,p,Vector3(.072,.207,.072),"rod")
 for s in [-1,1]:
  r.put(gilding,p+Vector3.UP*.11*s,Vector3(.084,.029,.084),"rod")
  r.put(iron,p+Vector3.UP*.135*s,Vector3.ONE*.069,"orb")
 var end=p+inwards*length
 r.put(iron,p.lerp(end,.5),Vector3(length,.068,.046))
 for s in [-1,1]:
  var start=p+inwards*length*.45
  for j in range(1,12):
   var t=j/11.
   var q=p+inwards*length*(.45+.447*sin(2.61*t))+Vector3.UP*s*(.031+.083*(1.-cos(t*3.54)))
   r.beam(iron,start.lerp(q,-.087),q.lerp(start,-.087),.048-t*.026)
   start=q
  r.put(gilding,start,Vector3.ONE*.038,"orb")
 for i in 4:
  var anchor=p.lerp(end,.072+.241*i)
  r.put(gilding,anchor+Vector3.FORWARD*.03,Vector3(.027,.027,.015),"orb")
 r.put(iron,end,Vector3(.093,.093,.042)).rotation.z=.785
 r.put(studs,end+Vector3.FORWARD*.023,Vector3.ONE*.022,"orb")

func pull(side):
 var a=Vector3(side*.222,1.517,5.145)
 var mount=r.put(iron,a,Vector3(.166,.166,.052))
 mount.rotation.z=PI/4.
 r.put(gilding,a+Vector3.FORWARD*.022,Vector3(.14,.044,.14),"rod").rotation.x=PI*.5
 for j in 12:
  var phi=j*PI/6.
  r.put(studs,a+Vector3(.058*cos(phi),.058*sin(phi),-.046),Vector3.ONE*.013,"orb")
 r.put(iron,a+Vector3.FORWARD*.052,Vector3(.091,.096,.135),"orb")
 for k in [-1,1]:
  r.put(iron,a+Vector3(k*.031,0,-.116),Vector3(.023,.06,.048),"orb")
 var center=a+Vector3(0,-.107,-.116)
 r.beam(iron,center+Vector3(-.068,.113,0),center+Vector3(.068,.113,0),.033)
 for i in 40:
  var left=i*TAU/40.
  var right=(i+1)*TAU/40.
  var p=center+Vector3(.092*cos(left),.115*sin(left),-.009*cos(left))
  var q=center+Vector3(.092*cos(right),.115*sin(right),-.009*cos(right))
  r.beam(gilding if i in [1,5,14,18,22,26,27,32,33,37] else iron,p.lerp(q,-.12),q.lerp(p,-.12),.028-.005*sin(left))
 var strike=a-Vector3.UP*.226
 r.put(iron,strike,Vector3(.139,.085,.107),"orb")
 r.put(studs,strike+Vector3.FORWARD*.051,Vector3(.062,.066,.019),"orb")
 if side<0:
  var key=Vector3(-.084,1.105,5.15)
  r.put(gilding,key,Vector3(.064,.133,.031),"orb")
  r.put(charcoal,key+Vector3(0,.024,-.016),Vector3(.027,.027,.012),"orb")
  r.put(charcoal,key+Vector3(0,-.002,-.016),Vector3(.014,.039,.012))

func sconce(side):
 var p=Vector3(side*1.49,1.947,4.768)
 r.put(iron,p+Vector3(0,-.102,.22),Vector3(.133,.39,.085))
 r.beam(iron,p+Vector3(0,-.184,.222),p,.032)
 r.beam(iron,p,p+Vector3.BACK*.214,.052)
 for k in range(5):
  var dim=.091+.037*k
  r.put(gilding if k%3==1 else iron,p+Vector3.UP*k*.021,Vector3(dim,.026,dim),"rod")
 for i in 8:
  var a=i*PI*.25
  var anchor=p+Vector3(.102*cos(a),.083,.102*sin(a))
  r.beam(iron,anchor,anchor+Vector3.UP*.039,.008)
  r.put(studs,anchor+Vector3.UP*.039,Vector3.ONE*.015,"orb")
 r.candle(p+Vector3.UP*.097,.376+.058*side)
 r.light(p+Vector3(0,.567,-.281),"ffb665",2.61,1.56)
