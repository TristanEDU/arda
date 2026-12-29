extends RefCounted
# Keep the measured boundary of a single flag and re-triangulate only
# its face. Two worn lips descend to a narrow bed of dark lime. The
# ends die into existing chips, right on the rim vertices.
var tool:SurfaceTool
var uv:Vector2
var color:Color
var at:int
var rim
var top:float
var noise=RandomNumberGenerator.new()

static func piece(p:Vector3):
 if absf(p.x-2.519)<.002 and absf(p.z-2.888)<.002:return 1
 if absf(p.x+2.794)<.002 and absf(p.z+.268)<.002:return 2
 return 0

func emit(p:Vector3,shade=1.,normal=Vector3.UP):
 tool.set_uv(uv+Vector2(p.x,p.z)*.491)
 tool.set_color(Color(color.r,shade,color.b))
 tool.set_normal(normal)
 tool.add_vertex(p)
 at+=1
 return at-1

func triangle(a,b,c):
 if a[1]==b[1] or a[1]==c[1] or b[1]==c[1]:return
 var up=(b[0]-a[0]).cross(c[0]-a[0]).y
 if up==0.:return
 for v in [a,b,c] if up<0. else [a,c,b]:tool.add_index(v[1])

func fill(face):
 var outline=PackedVector2Array()
 for v in face:outline.append(Vector2(v[0].x,v[0].z))
 var triangles=Geometry2D.triangulate_polygon(outline)
 if triangles.is_empty():
  push_error("Cannot fit broken flag")
  return
 for i in range(0,triangles.size(),3):
  triangle(face[triangles[i]],face[triangles[i+1]],face[triangles[i+2]])

func join(left,right):
 for i in 4:
  triangle(left[i],left[i+1],right[i+1])
  triangle(left[i],right[i+1],right[i])

func fit(id:int,builder,edge,first:int,begin:int,origin:Vector2,tone:Color):
 tool=builder
 rim=edge
 uv=origin
 color=tone
 at=begin
 top=rim[0].y
 var support=id==1
 var a=5 if support else 7
 var b=15 if support else 31
 var l=[]
 var r=[]
 for i in range(a,b+1):l.append([rim[i],first+i])
 for i in range(b,rim.size()+a+1):r.append([rim[i%rim.size()],first+i%rim.size()])
 var start=rim[a]
 var end=rim[b]
 # The narrow neck of the brass tie crosses the long section.
 var bends=[Vector2(2.57,2.531),Vector2(2.593,2.57),Vector2(2.584,2.614),
  Vector2(2.665,2.699),Vector2(2.717,2.705),Vector2(2.798,2.784),
  Vector2(2.871,2.849),Vector2(2.921,2.841),Vector2(3.006,2.874)] if support else [
  Vector2(-2.67,-.582),Vector2(-2.723,-.588),Vector2(-2.84,-.509),
  Vector2(-2.835,-.484),Vector2(-2.938,-.412),Vector2(-2.989,-.427),
  Vector2(-3.149,-.205),Vector2(-3.185,-.219),Vector2(-3.261,-.107),
  Vector2(-3.294,-.094),Vector2(-3.307,-.042)]
 noise.seed=13899+id
 var points=[start]
 for turn in bends:points.append(Vector3(turn.x,top,turn.y))
 points.append(end)
 var pieces=[]
 var pad=[]
 pad.resize(5)
 pad.fill(l[0])
 for i in points.size()-1:
  var x=points[i]
  var y=points[i+1]
  var span=x.distance_to(y)
  var count=ceili(span/.013)
  # Use the normal of each segment. A short reversal at a cleavage
  # cannot make a side wall fold over its neighbour.
  var dir=Vector3.UP.cross((y-x).normalized())
  for j in count:
   if i==0 and j==0:continue
   var s=float(j)/count
   var step=span/count
   var p=x.lerp(y,s)+dir*(noise.randf_range(-.207,.207)*step if j else .0)
   var width=(.0031 if support else .0018)*noise.randf_range(.58,1.21)
   if i in [1,5,8]:width*=1.29
   var normal=dir
   if j==0:
    var prev=(x-points[i-1]).normalized()
    normal=Vector3.UP.cross((prev+(y-x).normalized()).normalized())
    width=minf(width,.00133)
   var row=[]
   for k in range(-2,3):
    var v=p+normal*float(k)*width
    var n=Vector3.UP
    var value=1.
    if k==0:
     v.y-=minf(.0053,width*2.631)
     value=.041
    elif absi(k)==1:
     value=.43
     n=(n-normal*float(k)*.695).normalized()
     v.y-=width*.47
    row.append([v,emit(v,value,n)])
   join(pad,row)
   pad=row
   pieces.append(row)
 var cap=[]
 cap.resize(5)
 cap.fill(l[-1])
 join(pad,cap)
 # Looking along the split, the first boundary runs along its right
 # side. The two polygons meet the stone lips on exactly the same indices.
 for i in range(pieces.size()-1,-1,-1):l.append(pieces[i][4])
 for row in pieces:r.append(row[0])
 fill(l)
 fill(r)
 return at
