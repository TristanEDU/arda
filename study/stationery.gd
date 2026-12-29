extends RefCounted
## The same pad, saved correspondence, rolls and loose sheets can be seen
## from both sides. The rolled edges have an exposed spiral of paper.
var g
var shadow=preload("res://pages.gd").new()
var r
var phase=0
var seam
var brass
var rust
var fibre
const CUT=[.0,.25,.5,.746,1.]
const POST=Vector3(-.628,1.061,-.156)
const ANGLE=-.173

func begin(room):
 r=room
 seam=r.mat("b89765","quatrefoil_jacquard_fabric")
 brass=r.worked("bc8d4d",.81)
 rust=r.mat("723b28","brown_leather")
 fibre=r.mat("a87e53","quatrefoil_jacquard_fabric")

func finish():
 var m=ShaderMaterial.new()
 m.shader=preload("res://missive.gdshader")
 m.set_shader_parameter("sheets",preload("res://stationery.png"))
 m.set_shader_parameter("creases",preload("res://brown_leather_normal.jpg"))
 preload("res://irradiance.gd").resting(m,"writing")
 r.air.joinery.append(m)
 shadow.install(r,m)
 g=null

func add(v):
 g.set_uv(v[1])
 g.set_uv2(v[3])
 g.set_normal(v[2])
 g.set_color(v[4])
 g.add_vertex(v[0])

func triangle(a,b,c):
 var normal=(b[0]-a[0]).cross(c[0]-a[0])
 if normal.length_squared()<.00000000000000001:return
 if normal.dot(a[2]+b[2]+c[2])>0:
  add(a);add(c);add(b)
 else:
  add(a);add(b);add(c)

func point(p,n,u,v,mode=0,tint=Color.WHITE):
 var x=lerpf(.009,.991,clampf(u,0.,1.))
 var y=lerpf(CUT[mode]+.005,CUT[mode+1]-.005,clampf(v,0.,1.))
 return [p,Vector2(x,y),n,Vector2(mode,phase),tint]

func grid(cols,rows,code):
 var prev=[]
 for j in rows+1:
  var line=[]
  for i in cols+1:
   line.append(code.call(i/float(cols),j/float(rows)))
   if i and j:
    triangle(prev[i-1],prev[i],line[i])
    triangle(prev[i-1],line[i],line[i-1])
  prev=line

func sheet(p,ang,width,height,mode,turn=.016,dye=Color.WHITE):
 g=shadow.surface(p)
 var a=Vector3.RIGHT.rotated(Vector3.UP,ang)
 var b=Vector3.BACK.rotated(Vector3.UP,ang)
 shadow.leaf(p,a*width*.5,b*height*.5,turn)
 grid(18,12,func(u,v):
  var ripple=.001316*sin(31.*u+v*2.46)+.00098*cos(7.*u-19.*v)
  var crease=.0028*maxf(0.,.75-absf(u-.462)*7.)
  var edge=pow(u,4.)*pow(v,3.)
  var lift=turn*edge+crease+ripple*.58+.001
  var x=(u-.5)*width+.00079*sin(v*38.)
  var z=(v-.5)*height-.35*turn*edge+.00067*sin(51.*u-v)
  var n=(Vector3.UP-a*turn*edge*4./width-b*turn*edge*3./height).normalized()
  return point(p+a*x+b*z+Vector3.UP*lift,n,u,v,mode,dye)
  )

func desk():
 var p=Vector3(-.015,1.058,-.532)
 g=shadow.surface(p)
 var edge=r.mat("37231e","brown_leather")
 r.put(edge,p-Vector3.UP*.0042,Vector3(1.56,.008,1.08))
 shadow.leaf(p,Vector3.RIGHT*.78,Vector3.BACK*.54,.0)
 grid(36,25,func(u,v):
  var lift=.0018+.00048*sin(23.4*u+v*7.)+.00062*cos(19.5*v-u*3.)
  var pos=p+Vector3(1.56*(u-.5),lift,1.08*(v-.5))
  return point(pos,Vector3.UP,u,v,3,Color("d4c5b7"))
  )
 # A pair of maps underneath the tower of volumes. The corners have
 # come loose. Smaller strips bookmark a crossing in a separate account.
 sheet(Vector3(-1.612,1.051,-.148),-.123,.418,.313,2,.026,Color("c5ad8b"))
 sheet(Vector3(1.479,1.051,-.157),.218,.455,.298,1,.015,Color("d7b68c"))
 sheet(Vector3(-1.166,1.052,-.938),.23,.527,.413,1,.021,Color("c9b590"))
 sheet(Vector3(-.615,1.061,-.725),-.31,.237,.132,2,.012,Color("dcb795"))
 # The edge is scattered with flecks from the quill, an ink stain
 # by the well and a few leaves fallen out of the botanical studies.
 for i in 22:
  var theta=i*4.38
  var radius=.084+.037*sin(i*1.73)+.043
  var q=Vector3(-.581+.86*radius*cos(theta),1.0617,-.449+radius*sin(theta))
  var w=.002+.005*pow(.5+.5*cos(i),3.)
  r.put(r.mat("271b15"),q,Vector3(w,.00074,w*.84),"orb")
 for mark in [[-1.187,-.234,.082,7],[-1.312,-.344,.071,8],[-.829,-.072,.051,7],[-.928,-.073,.063,6],
              [-1.802,-.416,.094,4],[1.127,-.082,.097,7],[1.177,-.19,.078,5],[.185,-1.144,.092,4]]:
  var dir=Vector3(cos(mark[0]*28.),0.,sin(mark[1]*35.))
  var high=1.058 if abs(mark[0])>1.27 else 1.053
  r.botany.leaf(Vector3(mark[0],high,mark[1]),dir,Vector3.UP,mark[2],mark[3],0.,.95)
 envelope()

func mail(u,v,lift):
 return POST+Vector3((u-.5)*.29,lift,.186*(v-.5)).rotated(Vector3.UP,ANGLE)

func envelope():
 sheet(POST,ANGLE,.291,.188,0,.004,Color("e3c398"))
 # Fold the two side gores and the lower one before the closing flap.
 # The triangular folds meet beneath the impressed sealing wax.
 for j in 4:
  var a=[Vector2(0,0),Vector2(1,1),Vector2(0,1),Vector2(1,0)][j]
  var b=[Vector2(0,1),Vector2(1,0),Vector2(1,1),Vector2(0,0)][j]
  var end=[Vector2(.64,.5),Vector2(.36,.5),Vector2(.52,.364),Vector2(.49,.661)][j]
  var level=.003+.00178*j
  var light=[.75,.92,.842,1.][j]
  grid(14,7,func(u,v):
   var uv=a.lerp(b,u).lerp(end,v)
   var along=.00038*cos(27.*u)*sin(PI*v)
   var high=level+along+.0016*sin(PI*v)+.0017*pow(u,6.)*(1.-v)
   var tint=light*(.59+.41*smoothstep(.0,.084,minf(u,1.-u)))
   var n=Vector3(.016*sin(28.*u),1.,.05*cos(PI*v)).normalized()
   return point(mail(uv.x,uv.y,high),n,uv.x,uv.y,0,Color(tint,tint*.947,tint*.833,1.))
   )
  for i in 2:
   var start=mail(a.x,a.y,level)
   var stop=mail(b.x,b.y,level)
   r.beam(fibre,start,stop,.0017)
   a=a.lerp(end,.004)
   b=b.lerp(end,.004)
 # Rust and gilt cords wrap under the seal. Their two tails part at the fold.
 for s in [-1.,1.]:
  var last=mail(.5, .53,.013)
  for i in range(1,13):
   var t=i/12.
   var tip=mail(.5+s*(.031*t+.025*sin(3.*t)),.54+.364*t,.013-.005*t)
   r.beam(rust,last,tip,.0058)
   r.beam(seam,last+Vector3(.0003,.002,.0),tip+Vector3(.0003,.002,.0),.0013)
   last=tip

# Only the parcel over the writing desk's edge drapes between two
# surfaces. A world-space height test used to catch the rolls upstairs.
func scroll(p,angle,desk_edge=false):
 g=shadow.surface(p)
 phase+=1
 var e=Vector3.RIGHT.rotated(Vector3.UP,angle)
 if desk_edge:e=(e-Vector3.UP*.019).normalized()
 var side=Vector3.BACK.rotated(Vector3.UP,angle)
 var u0=.063*sin(phase*5.)+.075
 var width=.482+.017*cos(phase*2.)
 shadow.roll(p,e,side,width)
 var which=2 if phase in [2,6,9] else (1 if phase%3 else 0)
 var seam_angle=-1.374+sin(phase*4.45)*.751
 var dyestuff=Color("efd6ad")*(.839+.1*sin(phase*6.67))
 grid(18,28,func(u,v):
  var a=seam_angle+TAU*v
  var radial=Vector3.UP*cos(a)+side*sin(a)
  var rip=.00048*cos(23.*a+u*5.)+.00042*sin(43.*u+a*4.)
  var flare=pow(absf(u-.5)*2.,4.)
  var radius=.034+.0025*v+rip+.00186*flare+.0024*pow(v,15.)
  var x=(u-.5)*width+flare*(.00106*cos(7.*a)+.00071*sin(15.*a))
  return point(p+e*x+radial*radius,radial,u,.048+.873*v,which,dyestuff)
  )
 for s in [-1.,1.]:
  var stop=p+e*width*.5*s
  # End grain of the winding. A three-turn spiral exposes the hollow core.
  grid(63,2,func(u,v):
   var a=seam_angle+u*TAU*3.
   var radial=Vector3.UP*cos(a)+side*sin(a)
   var tip=stop+radial*(.011+.0218*u+.008*v)+e*s*(.0015*sin(5.*a)+.00094*v)
   var tone=Color("cbb594")*(.55+.41*v)
   return point(tip,e*s,u,v,0,tone)
   )
  r.beam(r.dark,stop-e*s*.004,stop+e*s*.0006,.025)
  r.beam(brass,stop-e*s*.041,stop-e*s*.036,.08)
  r.beam(brass,stop-e*s*.038,stop-e*s*.025,.075)
  r.beam(seam,stop-e*s*.028,stop-e*s*.026,.078)
 var link=p+e*(u0-.04)
 var belt=rust if phase%2==0 else r.mat("343e35","brown_leather")
 r.beam(belt,link-e*.029,link+e*.029,.081)
 for i in range(-3,4):
  var a=link+e*(i*.004)
  r.beam(fibre,a,a+e*.003,.084)
 var left=link+Vector3.UP*.039
 var tip=left+side*.041-Vector3.UP*.028
 r.beam(fibre,left,tip,.004)
 for k in 2:
  var start=tip
  for j in 7:
   var u=(j+1)/7.
   var q=tip+side*(u*.058)+e*float(k*2-1)*sin(u*1.9)*.043+Vector3.UP*(-.047*u+.001*sin(u*21.))
   if desk_edge:
    var level=1.061 if q.x<.76 else 1.051
    q.y=lerpf(q.y,level,smoothstep(.45,.93,u))
   r.beam(fibre,start,q,.0031)
   start=q
