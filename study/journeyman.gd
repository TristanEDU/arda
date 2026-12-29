extends RefCounted

const Rug=preload("res://rug.gd")
const UP=Vector3.UP
const FLAME=Vector3(-1.464,0.,3.558)
var r
var iron
var brass
var gold
var wood
var leather
var random=RandomNumberGenerator.new()

func fit(room):
 r=room
 random.seed=6127
 iron=r.worked("624433",.725)
 brass=r.worked("b98847",.714)
 gold=r.worked("dbb364",.29)
 wood=r.mat("f7ebbb","wood_table_001").duplicate()
 wood.uv1_scale=Vector3(5.,1.53,5.)
 wood.normal_scale=.819
 leather=r.mat("db9862","brown_leather")
 beacon()
 stick()
 cuttings()

func beacon():
 # A pierced little watch lantern, set down on the pile facing into the hall.
 var foot=FLAME+UP*(Rug.level(FLAME)-.0015)
 for band in [[.014,.027,.224,iron],[.026,.017,.231,brass],[.037,.012,.22,iron],
  [.045,.009,.218,gold],[.06,.03,.184,iron],[.073,.013,.216,brass],
  [.339,.019,.228,brass],[.357,.017,.232,iron],[.365,.01,.243,gold],
  [.377,.013,.245,iron],[.446,.033,.083,iron],[.467,.008,.102,brass]]:
  r.put(band[3],foot+UP*band[0],Vector3(band[2],band[1],band[2]),"turned")
 r.candle(foot+UP*.074,.153)
 var pos=foot+UP*.264
 r.light(pos+Vector3(-.063,.014,-.091),"ffc886",2.28,1.186)
 var backing=r.mat("ff923b","",.67,.077)
 var lathe=SurfaceTool.new()
 lathe.begin(Mesh.PRIMITIVE_TRIANGLES)
 var line=[[.124,.381],[.111,.389],[.081,.404],[.066,.421],[.055,.438],[.038,.441]]
 for i in 48:
  var a=i*PI/24.
  var b=(i+1)*PI/24.
  var one=Vector3(cos(a),0.,sin(a))
  var two=Vector3(cos(b),0.,sin(b))
  for j in range(1,line.size()):
   var v=line[j-1]
   var w=line[j]
   var p=foot+UP*v[1]+one*v[0]
   var q=foot+UP*v[1]+two*v[0]
   var u=foot+UP*w[1]+one*w[0]
   var t=foot+UP*w[1]+two*w[0]
   for corner in [p,q,t,p,t,u]:lathe.add_vertex(corner)
   if i%6==0:r.beam(brass,p,u,.0073)
  if i%3==0:r.put(backing,foot+UP*.453+one*.042,Vector3(.006,.014,.006),"orb")
 lathe.generate_normals()
 var shade=MeshInstance3D.new()
 shade.mesh=lathe.commit()
 shade.material_override=iron
 r.add_child(shade)
 for side in [-1.,1.]:
  var axis=Vector3(.844,0.,.536)*.067*side
  var last=foot+UP*.463+axis*.433
  for i in range(1,15):
   var a=i*.2244
   var v=foot+UP*(.539-.074*cos(a))+axis*sin(a)
   r.beam(brass,last,v,.008)
   last=v
  r.put(gold,last,Vector3(.021,.023,.021),"orb")
 for j in 8:
  var a=j*TAU/8.+.332
  var b=a+TAU/8.
  var one=Vector3(cos(a),.0,sin(a))*.097
  var two=Vector3(cos(b),.0,sin(b))*.097
  var top=foot+one+UP*.337
  var base=foot+one+UP*.071
  r.beam(iron,base,top,.013)
  for xy in [[.078,.147],[.276,.337]]:
   var far=foot+(one+two)*.5+UP*xy[1]
   for v in [one,two]:r.beam(brass,foot+v+UP*xy[0],far,.006)
  r.put(gold,base.lerp(top,.18),Vector3(.016,.023,.016),"orb")
  r.put(gold,base.lerp(top,.83),Vector3(.016,.023,.016),"orb")
  r.beam(brass,base+UP*.05,base+UP*.05+two-one,.0041)
  r.beam(brass,top-UP*.046,top-UP*.046+two-one,.0041)
 r.block(FLAME.x,FLAME.z,.228,.228)

# Set an old ash walking stick against the projecting upper moulding.
# The hand-wound grip follows the twists of the wood, including the knot.
func shaft(t):
 var drift=.017*sin(t*7.2+.57)+.012*sin(28.211*t)+.003*sin(t*66.)
 var forward=.016*sin(17.467*t+.436)-.017*t
 var contact=smoothstep(.73,.952,t)
 var x=lerpf(-1.79-.272*t+drift,-2.055-.131*(t-.952),contact)
 var z=lerpf(4.584+forward,4.489,.12+.88*contact)
 return Vector3(x,.003+2.159*t,z)

func section(t,a):
 var wrinkle=.0021*sin(a*6.+t*20.)+.0013*cos(a*9.+23.*t)
 var knot=.013*exp(-pow((t-.558)*32.,2.))+.0055*exp(-pow((t-.195)*76.,2.))
 var rad=.019+.016*t+.002*sin(t*53.)+wrinkle+knot
 return shaft(t)+Vector3(cos(a)*rad,.0,sin(a)*(rad*.958+.001))

func coil(material,t0,t1,radius,wire,rounds):
 var last
 var n=ceili(rounds*21.)
 for j in n+1:
  var t=float(j)/n
  var a=t*TAU*rounds
  var point=shaft(lerpf(t0,t1,t))+Vector3(radius*cos(a),0.,radius*sin(a))
  if j:r.beam(material,last,point,wire)
  last=point

func brace(m,a,b,radius):
 var prev=a
 for i in range(1,9):
  var t=i/8.
  var p=a.lerp(b,t)+Vector3(.0068*sin(t*PI),0,.0045*sin(t*PI))
  r.beam(m,prev,p,radius*(1.-.29*t))
  prev=p

func stick():
 var skin=SurfaceTool.new()
 skin.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 129:
  var t=i/128.
  for j in 18:
   var a=TAU*j/18.
   var n=section(t,a)-shaft(t)
   skin.set_normal(n.normalized())
   skin.add_vertex(section(t,a))
   if i>0:
    var k=i*18+j
    var w=i*18+(j+1)%18
    for v in [k-18,w-18,w,k-18,w,k]:skin.add_index(v)
 var root=MeshInstance3D.new()
 root.mesh=skin.commit()
 root.material_override=wood
 r.add_child(root)
 for spec in [[.0,.031,.042,iron],[.03,.037,.05,gold],[.037,.043,.045,brass],
  [.528,.537,.077,brass],[.569,.581,.092,iron],[.584,.589,.083,gold],
  [.594,.727,.072,leather],[.732,.746,.085,brass],[.746,.749,.089,gold],
  [.928,.936,.079,brass],[.94,.947,.078,gold],[.984,.998,.085,brass]]:
  var n=3 if spec[2]>.07 else 1
  if spec[3]==leather:n=12
  for i in n:
   r.beam(spec[3],shaft(lerpf(spec[0],spec[1],float(i)/n)),shaft(lerpf(spec[0],spec[1],(i+1.1)/n)),spec[2])
 coil(r.mat("bd8e4f","brown_leather"),.593,.731,.037,.009,14.7)
 coil(gold,.572,.587,.044,.0031,1.75)
 coil(gold,.751,.818,.034,.0038,2.4)
 var jewel=r.mat("366960","",.093,.294)
 var tip=shaft(1.)
 var bead=tip+UP*.111+Vector3(.008,0,-.013)
 r.put(jewel,bead,Vector3(.079,.157,.089),"bead")
 for i in 4:
  var a=i*TAU/4.+.43
  var direction=Vector3(cos(a),0,sin(a))
  var start=shaft(.963)+direction*.013
  var p=tip+direction*.067+UP*(.065+.008*sin(i))
  var c=bead+direction*.042+UP*.062
  var d=bead+direction*.019+UP*(.107+.012*cos(a))
  brace(wood,start,p,.042)
  brace(wood,p,c,.036)
  brace(wood,c,d,.023)
  r.put(wood,p,Vector3.ONE*.034,"orb")
  r.put(gold,d,Vector3(.009,.021,.009),"orb")
  r.beam(brass,p+direction*.018,c+direction*.013,.006)
 # Old red cord holding three small brass keepsakes.
 var point=shaft(.736)+Vector3(.04,.0,-.003)
 var cord=r.mat("802d1b")
 for k in 3:
  var end=point+Vector3(.037+.022*k,-.115-.084*k,-.031-.009*k)
  for i in 6:
   var a=point.lerp(end,i/6.)
   var b=point.lerp(end,(i+1)/6.)
   var bend=Vector3(.011,-.019,.0)
   r.beam(cord,a+bend*sin(i*PI/6.),b+bend*sin((i+1)*PI/6.),.005)
  r.put(brass,end,Vector3(.033,.041,.018),"orb")
  r.put(jewel,end-Vector3.BACK*.008,Vector3(.016,.024,.012),"orb")

# An armful of the same beech and hawthorn found on the mountain trail.
func cuttings():
 var state=r.botany.rng.state
 var lip=Vector3(-2.316,2.38,4.63)
 var umber=r.mat("ad7443","wood_table_001")
 var colours=[r.mat("ab3021"),r.mat("e86e34"),r.mat("802315")]
 var tips=[Vector3(.127,.614,.054),Vector3(-.353,.303,-.033),
   Vector3(.335,.363,.122),Vector3(.022,.358,-.24),Vector3(-.102,.45,.16),
   Vector3(.31,.224,-.155),Vector3(-.131,.268,-.128)]
 for i in tips.size():
  var trail=tips[i]
  var start=lip+Vector3(.021*cos(i*2.4),-.009,.02*sin(i*2.4))
  r.beam(umber,start+Vector3.DOWN*.09,start,.009)
  var prev=start
  for j in range(1,9):
   var u=j/8.
   var bend=trail*Vector3(.549,1.12,.44)
   var v=start+bend.lerp(trail,u)*u
   v.x+=.008*sin(j*1.71+i)
   v.y+=.012*cos(i+j*2.66)*u
   r.beam(umber,prev,v,.0091-.0058*u)
   prev=v
   if j<3:continue
   var a=i*2.889+j*2.451
   var d=Vector3(cos(a),.618-.26*u,sin(a))
   var limb=d*random.randf_range(.046,.144)
   var end=v+limb
   r.beam(umber,v,end,.0037)
   for k in [-1.,1.]:
    var axis=Vector3(cos(a+k),random.randf_range(-.83,.62),sin(a+k))
    var n=UP*.69+Vector3.FORWARD*.85
    var kind=9+([2,3,4,5,5,6,7,9,11][random.randi()%9] if i%3 else 12+random.randi()%4)
    var place=v.lerp(end,.53+.463*k)
    r.botany.leaf(place,axis,n,random.randf_range(.073,.118),kind,.148,.978)
   if (2*j+i*3)%7==1 or (j==8 and i%2):
    for k in 9:
     var b=k*2.395
     var p=end+Vector3(cos(b)*.024,-.01*(k%5),sin(b)*.023)
     r.beam(umber,end,p,.002)
     r.put(colours[random.randi()%3],p,Vector3(.018,.022,.018),"orb")
 for i in 13:
  var p=Vector3(random.randf_range(-2.027,-1.159),.0,random.randf_range(3.766,4.42))
  var axis=Vector3(cos(i*2.52),.0,sin(i*2.52))
  p.y=Rug.level(p+axis*.05)+.007
  r.botany.leaf(p,axis,UP,random.randf_range(.057,.099),13+random.randi()%4,0.,.846)
 r.botany.rng.state=state
