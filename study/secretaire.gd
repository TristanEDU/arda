extends RefCounted
## A walnut case on two telescoping runners. The top of the writing desk
## sits at 1.05 metres. The drawer must clear its apron and the hanging silk.
const BASE=Vector3(-.084,0.,0.)
const PULL=BASE+Vector3(.0,.627,.139)
const EXTENSION=.839
const SOCKET=[Vector2(.131,.175),Vector2(.375,.175),Vector2(.619,.175),Vector2(.865,.175),
 Vector2(.131,.495),Vector2(.375,.495),Vector2(.619,.495),Vector2(.865,.495),
 Vector2(.131,.813),Vector2(.375,.813),Vector2(.619,.813),Vector2(.865,.813)]
const DYE=["983929","125749","324b70","6c2641","26707b","642831","ab5322","53584c","84293e","94462a","1e6155","783122"]
const WASH=["fff1cb","e8deb5","eee3cf","e6c598","d7b181","fbebc6"]
var timber=ShaderMaterial.new()
var body=Node3D.new()
var runners=Node3D.new()
var ring=MeshInstance3D.new()
var lamp=OmniLight3D.new()
var letters=[]
var surface
var room

func start():
 surface=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func add(vertex):
 surface.set_normal(vertex[1])
 surface.set_uv(vertex[2])
 surface.set_color(vertex[3])
 surface.set_uv2(vertex[4])
 surface.add_vertex(vertex[0])

func face(a,b,c):
 var cross=(b[0]-a[0]).cross(c[0]-a[0])
 if cross.length_squared()<1.e-19:return
 if cross.dot(a[1]+b[1]+c[1])>.0:
  add(a);add(c);add(b)
 else:
  add(a);add(b);add(c)

func cloth(nx,ny,fn):
 var last=[]
 for j in ny+1:
  var row=[]
  for i in nx+1:
   row.append(fn.call(i,j))
   if i>0 and j>0:
    face(last[i-1],last[i],row[i])
    face(last[i-1],row[i],row[i-1])
  last=row

func finish(parent,material):
 var item=MeshInstance3D.new()
 surface.index()
 item.mesh=surface.commit()
 item.material_override=material
 parent.add_child(item)
 return item

func board(center,dimensions,radius=.003):
 # A small eased edge along each of the twelve arrises.
 var extents=dimensions*.5
 var inner=extents-Vector3.ONE*radius
 for axis in 3:
  for signum in [-1.,1.]:
   cloth(3,3,func(i,j):
    var v=Vector3.ZERO
    var s=(axis+1)%3
    var t=(axis+2)%3
    v[axis]=signum*extents[axis]
    v[s]=[-extents[s],-inner[s],inner[s],extents[s]][i]
    v[t]=[-extents[t],-inner[t],inner[t],extents[t]][j]
    var q=v.clamp(-inner,inner)
    var normal=(v-q).normalized()
    return [center+q+radius*normal,normal,Vector2.ZERO,Color.WHITE,Vector2.ZERO]
    )

func fitting(parent,mat,p,s,mesh="box"):
 var part=room.put(mat,p,s,mesh)
 part.reparent(parent,false)
 return part

func mount(r):
 room=r
 room.add_child(body)
 room.add_child(runners)
 body.position=BASE
 runners.position=BASE
 timber.shader=preload("res://cedar.gdshader")
 timber.set_shader_parameter("walnut",preload("res://walnut.png"))
 timber.set_shader_parameter("inlay",preload("res://willow.png"))
 timber.set_shader_parameter("lining",preload("res://stationery.png"))
 timber.set_shader_parameter("grain",preload("res://wood_table_001_normal.jpg"))
 start()
 board(Vector3(0.,.556,-.336),Vector3(1.202,.033,.788),.006)
 board(Vector3(0.,.637,.059),Vector3(1.258,.166,.063),.009)
 board(Vector3(0.,.6,-.704),Vector3(1.198,.117,.029))
 board(Vector3(0.,.65,-.787),Vector3(1.191,.023,.187))
 board(Vector3(0.,.574,-.332),Vector3(1.187,.005,.707),.0017)
 board(Vector3(0.,.547,.064),Vector3(1.271,.023,.068),.006)
 board(Vector3(0.,.704,.068),Vector3(1.279,.023,.063),.005)
 for s in [-1.,1.]:
  board(Vector3(.605*s,.617,-.335),Vector3(.027,.118,.765))
  board(Vector3(.605*s,.674,-.335),Vector3(.032,.014,.765))
 finish(body,timber)
 start()
 for s in [-1.,1.]:board(Vector3(s*.621,.61,-.49),Vector3(.03,.113,1.054),.003)
 finish(runners,timber)
 var dark=r.mat("3d251d","wood_table_001")
 var alloy=r.worked("eaba62",.52)
 var hand=alloy.duplicate()
 hand.shader=preload("res://handle.gdshader")
 r.put(dark,BASE+Vector3(0.,.682,-.31),Vector3(1.207,.038,.865))
 var recess=r.worked("794920",.83)
 for s in [-1.,1.]:
  r.put(dark,BASE+Vector3(.651*s,.632,-.528),Vector3(.055,.172,1.11))
  fitting(body,alloy,Vector3(.605*s,.6813,-.334),Vector3(.005,.0015,.752))
  for j in 7:
   fitting(body,recess,Vector3(.605*s,.682,-.638+j*.101),Vector3(.013,.005,.013),"orb")
  for h in [.57,.689]:
   fitting(body,alloy,Vector3(.608*s,h,.093),Vector3(.022,.022,.01),"orb")
  fitting(body,recess,Vector3(.0,.635+s*.067,.097),Vector3(1.247,.005,.005))
 fitting(body,recess,Vector3(0.,.653,.098),Vector3(.134,.017,.134),"rod").rotation.x=PI*.5
 fitting(body,alloy,Vector3(.0,.652,.108),Vector3(.052,.051,.052),"ring").rotation.x=PI*.5
 for i in 12:
  var a=i*PI/6.
  var leaf=fitting(body,alloy,Vector3(sin(a)*.045,.652+cos(a)*.045,.108),Vector3(.012,.031,.007),"orb")
  leaf.rotation.z=-a
 fitting(body,recess,Vector3(0.,.661,.127),Vector3(.055,.046,.058),"orb")
 fitting(body,hand,Vector3(.0,.661,.146),Vector3(.039,.038,.03),"orb")
 ring.mesh=TorusMesh.new()
 ring.mesh.inner_radius=.045
 ring.mesh.outer_radius=.057
 ring.mesh.rings=48
 ring.mesh.ring_segments=12
 ring.material_override=hand
 body.add_child(ring)
 lamp.position=Vector3(-.294,1.28,.972)
 lamp.light_color=Color("ffc986")
 lamp.omni_range=1.466
 lamp.light_specular=.692
 lamp.hide()
 room.add_child(lamp)
 for i in 6:
  letters.append(leaflet(i))
 travel(.0)
 present([])

func travel(u):
 var slide=smoothstep(.0,.96,u)
 body.position=BASE+Vector3.BACK*slide*EXTENSION
 runners.position=BASE+Vector3.BACK*slide*.51
 var angle=.249+.64*sin(u*PI)+.104*slide
 ring.rotation.x=PI*.5-angle
 ring.position=Vector3(.0,.661-.052*cos(angle),.14+.052*sin(angle))
 lamp.visible=u>.01
 lamp.light_energy=1.24*smoothstep(.093,.98,u)
 timber.set_shader_parameter("open",slide)

func offset(index):
 return Vector3((index%3-1)*.38,.581,-.482+floori(index/3.)*.284)

func pose(index,h):
 var o=letters[index]
 var letter=o[0]
 letter.position=offset(index)+Vector3.UP*(h*.058)
 letter.rotation=Vector3(.079*h,[-.103,.046,-.051,.038,.098,-.071][index]*(1.-h*.68),-.035*h)
 o[1].set_shader_parameter("lift",h)
 o[2].set_shader_parameter("more",h)
 return body.position+letter.position+Vector3.UP*.016

func present(kinds):
 var mask=0
 for i in letters.size():
  var open=i<kinds.size() and kinds[i]>=0 and kinds[i]<12
  letters[i][0].visible=open
  if open:
   mask|=1<<i
   var seal=letters[i][2]
   seal.set_shader_parameter("stamp",SOCKET[kinds[i]])
   seal.set_shader_parameter("wax",Color(DYE[kinds[i]]))
   pose(i,.0)
 timber.set_shader_parameter("occupied",mask)

func leaflet(index):
 var slip=Node3D.new()
 body.add_child(slip)
 var ink=ShaderMaterial.new()
 ink.shader=preload("res://fold.gdshader")
 ink.set_shader_parameter("sheets",preload("res://stationery.png"))
 ink.set_shader_parameter("fibre",preload("res://brown_leather_normal.jpg"))
 ink.set_shader_parameter("wash",Color(WASH[index]))
 var wax=ShaderMaterial.new()
 wax.shader=preload("res://stamp.gdshader")
 wax.set_shader_parameter("matrix_set",preload("res://matrices.png"))
 wax.set_shader_parameter("tooth",preload("res://brown_leather_normal.jpg"))
 start()
 var turn=index*1.213
 var foot=Vector2(.321+.012*sin(turn),.207+.016*cos(turn))
 var corner=Vector2(.472+.007*index,.65)
 var texture_shift=Vector2(.021+index*.031,.041+.01*sin(turn))
 # Underfold, end folds, two gores crossing at the seal and a narrow braid.
 for layer in 5:
  var a=[Vector2.ZERO,Vector2.ZERO,Vector2.ONE,Vector2(0.,1.),Vector2(1.,0.)][layer]
  var b=[Vector2.ONE,Vector2(0.,1.),Vector2(1.,.0),Vector2.ONE,Vector2.ZERO][layer]
  var tip=[Vector2.ZERO,Vector2(.64,.45),Vector2(.364,.517),Vector2(.523,.311),corner][layer]
  var light=[.68,.829,.93,.842,1.][layer]
  cloth(22,16,func(i,j):
   var u=i/22.
   var v=j/16.
   var uv=Vector2(u,v) if !layer else a.lerp(b,u).lerp(tip,v)
   var point=(uv-Vector2(.5,.5))*foot
   var top=.0018+.00171*layer
   var ripple=.00047*sin(34.*uv.x+turn+5.*uv.y)+.00051*cos(17.*uv.y-5.*uv.x+turn)
   var curl=.01*pow(uv.x if index%2==0 else 1.-uv.x,6.)*pow(uv.y,3.)
   var high=top+ripple+curl+.001*sin(PI*v)
   var pos=Vector3(point.x+.00058*cos(29.*uv.y+turn),high,point.y+.00079*sin(turn+34.*uv.x))
   var n=Vector3(.03*sin(21.*uv.x),1.,-.032*cos(31.*uv.y)-curl*10.).normalized()
   var edge=smoothstep(.0,.04,minf(u,1.-u))
   var fade=light*(.51+.49*edge) if layer else light
   var map=texture_shift+uv*Vector2(.799,.162)
   return [pos,n,map,Color(fade,fade*.964,fade*.912),Vector2(.5,.0)]
   )
 # A woven silk tie emerges in two parts underneath the impressed wax.
 for s in [-1,1]:
  cloth(4,21,func(i,j):
   var v=j/21.
   var u=i/4.
   var x=.006+s*(.026+.006*sin(turn))*v*(1.87-v)+.012*(u-.5)+.0043*sin(v*4.+turn)
   var z=.011+(.114+.011*cos(turn+s))*v
   var y=.0132+.0018*sin(7.*v+turn)-smoothstep(.82,1.,v)*.007
   var ribbon=Color(DYE[[0,5,1,2,0,4][index]]) if i in [0,2,4] else Color("c58c4c")
   return [Vector3(x,y,z),Vector3.UP,Vector2(u*.14,.017+.147*v),ribbon,Vector2(1.,0.)]
   )
 finish(slip,ink)
 start()
 # The seal pools beyond the die in ten shallow layers. The lit face has
 # an 85 mm wide impression and a ragged skirt of cooled wax.
 var section=[[.0,.02],[.017,.02],[.033,.0206],[.041,.021],[.043,.0215],[.044,.0237],[.046,.0249],[.048,.0247],[.051,.0228],[.055,.0162],[.056,.011],[.053,.009]]
 cloth(76,section.size()-1,func(i,j):
  var a=i*TAU/76.
  var dir=Vector2(cos(a),sin(a))
  var spread=.0024*sin(4.*a+turn)+.00193*cos(7.*a+turn*2.)+.00127*sin(13.*a)+.00072*cos(19.*a)
  var gain=smoothstep(.0,.039,section[j][0])*smoothstep(2.,10.,j)
  var off=dir*(section[j][0]+gain*spread)
  var p=Vector3(.004+off.x,section[j][1]+gain*(.00152*cos(a*4.)+.00063*sin(16.*a)),.009+off.y)
  var w=[.0,.0,.0,-.071,-.473,-.673,-.189,.36,.754,.91,.995,1.7][j]
  var n=Vector3(dir.x*w,1.-maxf(w,.0),dir.y*w).normalized()
  return [p,n,Vector2(.5,.5)+off/.085,Color.WHITE,Vector2.ZERO]
  )
 finish(slip,wax)
 return [slip,ink,wax]
