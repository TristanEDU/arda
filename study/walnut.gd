extends RefCounted
# Rolled and beaded walnut edges. The books sit on a flat central panel.
# Front edge wears fastest where the writer's forearms come to rest.
const MOULDING=[
 [.034,.926],[.013,.928],[.006,.931],[.002,.939],[.002,.944],[.006,.949],
 [.016,.952],[.024,.959],[.028,.968],[.028,.983],[.024,.994],[.012,1.002],
 [.011,1.006],[.016,1.012],[.015,1.016],[.004,1.02],[.0,1.027],[.0,1.036],
 [.004,1.043],[.013,1.048],[.022,1.05],[.062,1.05]]
var surface=SurfaceTool.new()

func add(v):
 surface.set_normal(v[1])
 surface.add_vertex(v[0])

func tile(a,b,c):
 if (b[0]-a[0]).cross(c[0]-a[0]).dot(a[1]+b[1]+c[1])>0:
  add(a);add(c);add(b)
 else:
  add(a);add(b);add(c)

func corners():
 var run=[]
 for corner in 4:
  var side=Vector2(1.,1.) if corner==0 else Vector2(-1.,1.) if corner==1 else Vector2(-1.,-1.) if corner==2 else Vector2(1.,-1.)
  var centre=side*Vector2(1.804,.632)+Vector2(0.,-.6)
  for i in 9:
   var a=(corner+i/8.)*PI*.5
   var n=Vector2(cos(a),sin(a))
   run.append([centre,n])
  var next=centre
  var normal=Vector2(0.,1.)
  var length=84 if corner%2==0 else 27
  if corner%2==0:
   next.x*=-1.
   normal.y=side.y
  else:
   next.y=-1.2-centre.y
   normal=Vector2(side.x,.0)
  for k in range(1,length):
   run.append([centre.lerp(next,k/float(length)),normal])
 return run

func place(point,j):
 var size=MOULDING[j]
 var pos=point[0]+point[1]*(.071-size[0])
 var tangent=Vector2.RIGHT
 if j>0:
  var prev=MOULDING[j-1]
  var next=MOULDING[mini(MOULDING.size()-1,j+1)]
  tangent=Vector2(next[1]-prev[1],next[0]-prev[0]).normalized()
 var n=Vector3(point[1].x*tangent.x,tangent.y,point[1].y*tangent.x)
 var p=Vector3(pos.x,size[1],pos.y)
 var tooth=pow(maxf(0.,cos(pos.x*17.+p.y*43.+pos.y*34.)*cos(pos.y*131.+p.y*72.)),7.)
 var damage=.00068*sin(147.*pos.x+55.*pos.y+33.*p.y)-.0058*tooth
 var rub=smoothstep(-.05,.093,p.z)*(1.-smoothstep(.415,.93,absf(p.x)))
 if j<MOULDING.size()-1:
  p+=n*(damage-.0016*rub)
 return [p,n]

func build(r):
 var row=corners()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var last=[]
 for j in MOULDING.size():
  var ring=[]
  for a in row:ring.append(place(a,j))
  if last.size():
   for i in row.size():
    var k=(i+1)%row.size()
    tile(last[i],ring[i],ring[k])
    tile(last[i],ring[k],last[k])
  if j in [0,MOULDING.size()-1]:
   var is_top=j>0
   var n=Vector3.UP if is_top else Vector3.DOWN
   var centre=[Vector3(0.,MOULDING[j][1],-.6),n]
   for i in row.size():
    var k=(i+1)%row.size()
    tile(centre,[ring[i][0],n],[ring[k][0],n])
  last=ring
 surface.index()
 var m=ShaderMaterial.new()
 m.shader=preload("res://walnut.gdshader")
 m.set_shader_parameter("board",preload("res://walnut.png"))
 m.set_shader_parameter("grain",preload("res://wood_table_001_normal.jpg"))
 m.set_shader_parameter("wear",preload("res://brown_leather.jpg"))
 preload("res://irradiance.gd").resting(m,"writing")
 r.air.joinery.append(m)
 var slab=MeshInstance3D.new()
 slab.mesh=surface.commit()
 slab.material_override=m
 r.add_child(slab)
