extends RefCounted
# A closed volume has two bent boards, a rounded lettered back and a stack of
# sewn signatures. Nearby volumes share one indexed surface.
const HUES=["5a2f1e","253828","5a2923","192339","64391d","172d25"]
const RANGE=[.002,.139,.265,.391,.506,.629,.754,.871,.998]
const SPINES=[0,1,2,4,6,7]
const COLUMNS=[.004,.334,.669,.997]
const ROWS=[.005,.487,.995]
var tool
var shadow=preload("res://pages.gd").new()
var rng=RandomNumberGenerator.new()
var index=0
var axes
var origin
var style=-1
var run=[]
var w
var d
var h
var side
var warp=.002
var shade
var calf
var fittings
var parchment
var signature=0.

func _init():
 rng.seed=81941

func finish(room):
 if !index:return
 var material=ShaderMaterial.new()
 material.shader=preload("res://boards.gdshader")
 for key in ["board","tooling","hide","pores"]:
  var file={"board":"boards.png","tooling":"bindings.png","hide":"brown_leather.jpg","pores":"brown_leather_normal.jpg"}[key]
  material.set_shader_parameter(key,load("res://"+file))
 shadow.install(room,material)
 tool=null

func vertex(p,uv,mode,dye,normal):
 tool.set_color(dye)
 tool.set_uv(uv)
 tool.set_uv2(Vector2(mode,signature))
 tool.set_normal(axes*normal)
 tool.add_vertex(origin+axes*p)

func quad(a,b,c,e,mode,dye,normal,base=Vector2.ZERO,span=Vector2.ONE):
 var reversed=(c-a).cross(b-a).dot(normal)<0.
 for k in ([0,2,1,0,3,2] if reversed else [0,1,2,0,2,3]):
  var uv=base+span*Vector2(int(k==1 or k==2),int(k>=2))
  vertex([a,b,c,e][k],uv,mode,dye,normal)

func tint(value):
 return Color(value.r,value.g,value.b,1.)

func sheet(u,v,thick):
 var fold=pow(absf(2.*u-1.),8.)*pow(absf(2.*v-1.),7.)
 var edge=pow(1.-v,4.)
 var turn=pow(u,6.)
 var wear=.0021*sin(26.*u+signature)*edge+.0018*cos(33.*v+signature)*turn
 var lift=warp*(.64*v+.81*turn+.5*sin(v*4.1+signature))*edge
 # A battered corner and a raised joint close to the leather hinge.
 var joint=.0024*exp(-pow((v-.938)*38.,2.))
 return Vector3((w-.005*fold)*(u-.5),side*(h*.5-thick-joint)+lift+wear,(d-.006*fold)*(v-.5))

func cover(s):
 side=s
 var x=style%3
 var z=style/3
 var horizontal=COLUMNS[x+1]-COLUMNS[x]-.006
 var vertical=ROWS[z+1]-ROWS[z]-.007
 var margin=.008
 var normal=Vector3.UP*side
 var nx=10
 var ny=12
 for i in nx:
  var u=float(i)/nx
  var a=u+1./nx
  for j in ny:
   var v=float(j)/ny
   var b=v+1./ny
   var uv=Vector2(COLUMNS[x]+.003+(1.-v)*horizontal,ROWS[z]+.004+u*vertical)
   for corner in ([0,1,2,2,3,0] if side>0 else [0,2,1,2,0,3]):
    var q=a if corner in [1,2] else u
    var t=b if corner>=2 else v
    var face=uv+Vector2((v-t)*horizontal,(q-u)*vertical)
    var dir=Vector3(0.,side,0.)
    vertex(sheet(q,t,.0),face,0.,shade,dir)
   if j==0:
    quad(sheet(u,.0,.0),sheet(a,.0,.0),sheet(a,.0,margin),sheet(u,.0,margin),2.,calf,Vector3.FORWARD)
   if i in [0,nx-1]:
    var q=float(i!=0)
    quad(sheet(q,v,.0),sheet(q,b,.0),sheet(q,b,margin),sheet(q,v,margin),2.,calf,Vector3.RIGHT*(q*2.-1.))
 # Turned-in ends of the pasteboard.
 quad(sheet(.0,.0,margin),sheet(1.,.0,margin),sheet(1.,1.,margin),sheet(.0,1.,margin),2.,calf,-normal)

func section(segment,u,v):
 var ridge=.0016*sin(signature+22.*v)+.0009*cos(signature+13.*u+v*11.)+.00037*sin(72.*u)
 var erosion=ridge+(.004 if segment else .008)*sin(v*PI)
 var y=(h-.012)*(v-.5)
 if segment==0:return Vector3((w-.012)*(u-.5),y,-d*.5+.011+erosion)
 return Vector3(segment*(w*.5-.006-erosion),y,(d-.01)*(u-.5)+.006)

func pages():
 for segment in [-1,0,1]:
  var normal=Vector3.RIGHT*segment if segment else Vector3.FORWARD
  for i in 9:
   var u=i/9.
   var a=u+1./9.
   for j in 11:
    var v=j/11.
    var b=v+1./11.
    var color=tint(parchment*rng.randf_range(.794,1.))
    quad(section(segment,u,v),section(segment,a,v),section(segment,a,b),section(segment,u,b),3.,color,normal,Vector2(u,v),Vector2(1./9.,1./11.))

func shoulder(t,x):
 var ribs=pow(maxf(.0,cos((x-.02)*TAU*5.)),7.)*.0019
 var height=sin(t)*h*.512
 var width=cos(t)*(h*.284+ribs)
 return Vector3((x-.5)*w,height,d*.5+width-.002)

func back():
 var spine=SPINES[style]
 var low=RANGE[spine]+.004
 var high=RANGE[spine+1]-.004
 var count=24
 for j in 12:
  var t=PI*(j/12.-.5)
  var end=t+PI/12.
  for i in count:
   for k in [0,2,1,0,3,2]:
    var u=(i+int(k==1 or k==2))/float(count)
    var v=(j+int(k>=2))/12.
    var angle=PI*(v-.5)
    var normal=Vector3(0,sin(angle)*.68,cos(angle)).normalized()
    vertex(shoulder(angle,u),Vector2(lerpf(low,high,v),.005+.99*u),1.,shade,normal)
  for x in [.0,1.]:
   var s=Vector3.RIGHT*(x*2.-1.)
   for p in [shoulder(t,x),shoulder(end,x),Vector3((x-.5)*w,.0,d*.5-.005)]:
    vertex(p,Vector2.ZERO,2.,calf,s)

func corners():
 if style not in [2,5] and index%4:return
 var length=.038
 for s in [-1.,1.]:
  for top in [-1.,1.]:
   side=top
   for k in 6:
    var a=PI*.5*k/6.
    var b=a+PI/12.
    for t in [a,b,-1.]:
     var corner=Vector2.ZERO if t<0. else Vector2(cos(t),sin(t))*length
     var uv=Vector2(.5+s*(.5-corner.x/w),corner.y/d)
     var p=sheet(uv.x,uv.y,.0)+Vector3.UP*side*.0013
     vertex(p,Vector2.ZERO,4.,fittings,Vector3.UP*side)

# A few narrow placeholder leaves interrupt the gilt and calfskin.
func slips():
 var x=rng.randf_range(.24,.74)
 var span=rng.randf_range(.019,.074)
 var head=Vector3((x-.5)*w,.0,-d*.5+.027)
 var last=head
 var over=Vector3.RIGHT*span*.50
 var depth=rng.randf_range(.092,.161)
 var leaf=Color("caa36d").srgb_to_linear() if index%2 else Color("662411").srgb_to_linear()
 for j in range(1,9):
  var t=j/8.
  var edge=head+Vector3(sin(t*.7)*.017,.002*t-.025*t*t*t,-depth*t)
  var next=Vector3(1.,.027*t,t*.19).normalized()*span*.5
  var dye=tint(leaf*(.773+.13*sin(t*4.36)))
  quad(last-over,last+over,edge+next,edge-next,2.,dye,Vector3.UP)
  last=edge
  over=next

func volume(p,width,height,angle,top):
 tool=shadow.surface(p)
 index+=1
 # Choose with a short memory so bindings are distinct along one stack.
 var available=[]
 for i in range(6):
  if !run.has(i):available.append(i)
 style=available[rng.randi_range(0,available.size()-1)]
 run.push_back(style)
 if run.size()==4:run.pop_front()
 h=height
 w=width
 d=w*rng.randf_range(.665,.787)
 warp=rng.randf_range(-.001,.004)
 origin=p
 axes=Basis(Vector3.UP,angle+(PI if index%4==0 else .0))
 signature=rng.randf_range(.0,TAU)
 var wear=rng.randf_range(.761,1.)
 shade=Color(wear,wear*.961,wear*.933)
 calf=Color(HUES[style]).srgb_to_linear()
 var age=rng.randf_range(.519,.883)
 parchment=Color(age,age*.831,age*.614)
 fittings=Color("c98e50").srgb_to_linear()
 shadow.book(origin,axes,w,h,d)
 cover(-1.)
 cover(1.)
 pages()
 back()
 corners()
 if (top or index%3==1) and height>.06:slips()
