extends RefCounted
# An ash pan, scissor tongs and poker hung from one hand-forged standard.
# A single mesh carries the forged iron and rubbed brass in vertex colour.
const FOOT=Vector3(-3.456,-.00082,-1.431)
const IRON=Color(.224,.211,.21)
const GILT=Color(.948,.646,.297)
const HEAT=Color(.113,.089,.083)
const STEEL=Color(.447,.436,.431)
var g=SurfaceTool.new()

func point(p,n,tone):
 g.set_normal(n)
 g.set_color(tone)
 g.add_vertex(p)

func face(a,b,c,d,tone):
 var n=((b-a).cross(d-a)).normalized()
 if n.length_squared()<.1:return
 if n.x<0:n=-n
 point(a,n,tone);point(b,n,tone);point(c,n,tone)
 point(a,n,tone);point(c,n,tone);point(d,n,tone)

func wrought(path,radius,tone=IRON,sides=9):
 var count=path.size()
 var last=[]
 var guide=Vector3.RIGHT
 var closed=path[0].is_equal_approx(path[-1])
 for j in count:
  var section=[]
  var a=path[j-1] if j>0 else (path[-2] if closed else path[0])
  var b=path[j+1] if j<count-1 else (path[1] if closed else path[-1])
  var tangent=(b-a).normalized()
  if absf(guide.dot(tangent))>.999:guide=Vector3.BACK if absf(tangent.z)<.98 else Vector3.UP
  var side=tangent.cross(guide).normalized()
  guide=side.cross(tangent)
  var w=radius[j] if radius is Array else radius
  for i in sides:
   var angle=TAU*i/sides
   var n=guide*cos(angle)+side*sin(angle)
   var p=path[j]+w*n
   section.append([p,n])
  if last.size():
   for i in sides:
    var k=(i+1)%sides
    for v in [last[i],section[i],section[k],last[i],section[k],last[k]]:point(v[0],v[1],tone)
  if !closed and j in [0,count-1]:
   var normal=tangent*(-1. if j==0 else 1.)
   for i in sides:
    var k=(i+1)%sides
    point(path[j],normal,tone);point(section[i][0],normal,tone);point(section[k][0],normal,tone)
  last=section

func band(p,shape,tone=GILT):
 var line=[]
 var widths=[]
 for row in shape:
  line.append(p+Vector3.UP*row[0])
  widths.append(row[1])
 wrought(line,widths,tone,13)

func ring(p,x,y,size,r,tone):
 var contour=[]
 for i in 25:
  var a=i*TAU/24.
  contour.append(p+(x*cos(a)+y*sin(a))*size)
 wrought(contour,r,tone,8)

func standard():
 for i in 3:
  var away=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/3.)
  var toe=[]
  for spec in [[.003,.231],[.029,.161],[.087,.108],[.154,.072],[.184,.047],[.189,.019],[.162,.014],[.16,.033]]:
   toe.append(away*spec[0]+Vector3.UP*spec[1])
  wrought(toe,[.016,.017,.012,.011,.013,.016,.011,.006])
  var angle=TAU*i/3.+PI/3.
  var brace=[]
  for j in 18:
   var a=TAU*j/17.+angle
   var tip=Vector3(.023*cos(a),.145+j*.039,.023*sin(a))
   brace.append(tip)
  wrought(brace,.0038,STEEL,6)
 band(Vector3.ZERO,[[.082,.012],[.112,.027],[.156,.026],[.197,.021],[.773,.021],[.804,.034],[.831,.021],[1.023,.015],[1.094,.012]],IRON)
 for height in [.146,.178,.771,.794,.839,1.,1.036]:
  band(Vector3.UP*height,[[.0,.026],[.007,.032],[.014,.026]])
 var star=Vector3.UP*1.171
 for s in [-1.,1.]:
  var arc=[]
  for i in 18:
   var u=i/17.
   arc.append(star+Vector3(.013*sin(PI*u),.264*(u-.5),s*.064*sin(PI*u)*(.79+.21*u)))
  wrought(arc,.0065,GILT,8)
  var limb=[Vector3(0,.796,0),Vector3(0,.85,.038*s),Vector3(0,.91,.061*s),
   Vector3(0,.969,.127*s),Vector3(0,.979,.157*s)]
  wrought(limb,[.018,.011,.01,.008,.006],IRON)
 band(Vector3.UP*1.085,[[0.,.017],[.03,.011],[.077,.027],[.112,.016],[.216,.001]])
 wrought([Vector3(0,.977,-.191),Vector3(0,.977,.191)],.012)

func grip(p,end):
 ring(p+Vector3.UP*.933,Vector3.UP,Vector3.BACK,.026,.0063,GILT)
 band(p,[[.649,.011],[.663,.014],[.691,.011],[.782,.014],[.858,.012],[.893,.018],[.913,.008]])
 for i in [.666,.699,.839,.856,.874,.885]:
  band(p+Vector3.UP*i,[[.0,.015],[.004,.017],[.009,.015]],IRON)
 wrought([p+Vector3.UP*end,p+Vector3.UP*.667],.0095,IRON,10)

func spade(p):
 grip(p,.288)
 band(p,[[.259,.014],[.298,.019],[.343,.011]],STEEL)
 # Swage the back and the lip out of one sheet. The flange is thickened
 # with a wire return and the leading edge is abraded by the hearthstones.
 var rim=[]
 var last=[]
 var lip=[]
 for j in 9:
  var row=[]
  var t=j*.125
  var width=.059+.029*t
  for i in 13:
   var a=(i-6)/6.
   var edge=pow(abs(a),13.)
   var x=.013+.065*t+(.011+.024*edge)*(1.-.78*t*t*t)+.003*a*a
   var y=.311-.223*t+.012*abs(a)*t-.046*a*a*(1.-t)
   var q=p+Vector3(x,y,a*width)
   row.append(q)
   if j==8:lip.append(q)
  if j==0:rim.append_array(row)
  else:
   for i in 12:
    var tint=IRON.lerp(HEAT,.6*t)
    if j==8:tint=IRON.lerp(STEEL,.32)
    face(last[i],last[i+1],row[i+1],row[i],tint)
   rim.push_front(row[0])
   rim.append(row[-1])
  last=row
 wrought(rim,.0034,IRON,6)
 wrought(lip,.0024,STEEL,6)
 for s in [-1.,1.]:
  var stud=p+Vector3(.019,.253,s*.019)
  wrought([stud,stud+Vector3.RIGHT*.017],.0058,GILT)
 wrought([p+Vector3.UP*.286,p+Vector3(.03,.25,0),p+Vector3(.052,.208,0.)],.0074,IRON)

func tongs(p):
 grip(p,.621)
 for s in [-1.,1.]:
  var shape=[]
  for q in [[.0,.627],[.029,.561],[.031,.516],[.0,.426],[-.033,.296],[-.052,.193],[-.048,.134],[-.024,.126]]:
   shape.append(p+Vector3(.007*s,q[1],q[0]*s))
  wrought(shape,[.009,.008,.008,.008,.007,.008,.012,.004],IRON)
  var tip=p+Vector3(.007*s,.131,-.04*s)
  wrought([tip+Vector3(0,.029,-.01*s),tip+Vector3(.005,-.013,.017*s)],.0082,HEAT)
 var rivet=p+Vector3.UP*.426
 wrought([rivet-Vector3.RIGHT*.018,rivet+Vector3.RIGHT*.021],.013,GILT,12)
 wrought([rivet+Vector3.RIGHT*.02,rivet+Vector3.RIGHT*.025],.005,STEEL,9)

func poker(p):
 grip(p,.27)
 wrought([p+Vector3.UP*.286,p+Vector3.UP*.199,p+Vector3(.008,.125,0.),p+Vector3(.022,.081,.039)],
  [.0095,.009,.008,.002],HEAT)
 wrought([p+Vector3.UP*.231,p+Vector3(.006,.188,-.022),p+Vector3(.007,.15,-.036),p+Vector3(.023,.165,-.041)],
  [.009,.008,.005,.001],IRON)
 band(p,[[.27,.01],[.284,.013],[.308,.011]],STEEL)

func forge(room):
 g.begin(Mesh.PRIMITIVE_TRIANGLES)
 standard()
 for k in 3:
  var z=[-.153,.006,.157][k]
  var bend=[]
  for a in [[.0,.978],[.023,.98],[.04,.968],[.061,.966],[.081,.974],[.088,.991],[.096,1.]]:
   bend.append(Vector3(a[0],a[1],z))
  wrought(bend,[.009,.009,.008,.007,.006,.009,.004])
  var p=Vector3(.061,0.,z)
  if k==0:tongs(p)
  elif k==1:spade(p)
  else:poker(p)
 g.index()
 var frame=MeshInstance3D.new()
 frame.mesh=g.commit()
 frame.material_override=room.worked("d3c3b0",.746,true)
 room.add_child(frame)
 frame.position=FOOT
 frame.rotation.y=-.218
 room.block(FOOT.x+.026,FOOT.z,.386,.448)
