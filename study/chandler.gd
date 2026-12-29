extends RefCounted
# One draw for the whole casting and its beeswax. The flame stays a
# separate moving volume. Units are metres relative to the candlestick.
var points:=PackedVector3Array()
var normals:=PackedVector3Array()
var tex:=PackedVector2Array()
var tint:=PackedVector2Array()
var faces:=PackedInt32Array()
var phase:float
var hue:float
var height:float
var radius:float
var lean:=Vector3.ZERO
const TAUPE=.09
const BRONZE=.21
const GOLD=.36
const BEES=.65
const TEAR=.73
const POOL=.851
const SCALD=.971

func roll(grid: Array,count:int,level:float,shade:PackedFloat32Array):
 var start:=points.size()
 var rows:=grid.size()
 for i in rows:
  var band:PackedVector3Array=grid[i]
  var low:PackedVector3Array=grid[maxi(0,i-1)]
  var high:PackedVector3Array=grid[mini(rows-1,i+1)]
  for j in count:
   var next:=(j+1)%count
   var across:=band[next]-band[(j+count-1)%count]
   var along:=high[j]-low[j]
   var n:=along.cross(across).normalized()
   var v:=band[j]
   points.push_back(v)
   normals.push_back(n)
   tex.push_back(Vector2(height-v.y,hue))
   tint.push_back(Vector2(level,shade[i]))
   if i+1==rows:continue
   var a:=start+i*count+j
   var b:=start+i*count+next
   faces.push_back(a)
   faces.push_back(b)
   faces.push_back(a+count)
   faces.push_back(a+count)
   faces.push_back(b)
   faces.push_back(b+count)

func turn(origin:Vector3,section:Array,count:int,level:float,wear:float=0.,squash:float=1.):
 var rings:=[]
 var grade:=PackedFloat32Array()
 for row in section:
  var rim:=PackedVector3Array()
  for i in count:
   var a:=TAU*i/count
   var w:float=row[1]*(1.+wear*(sin(3.*a-phase)+.46*sin(7.*a+phase)))
   rim.push_back(origin+Vector3(w*cos(a),row[0],w*sin(a)*squash))
  rings.push_back(rim)
  grade.push_back(row[2])
 roll(rings,count,level,grade)

func holder():
 # A shallow dish on a weighted foot. Horizontal arrises catch the fire.
 turn(Vector3.ZERO,[
  [-.005,.043,.47],[.0004,.049,.44],[.004,.049,.71],
  [.006,.045,.95],[.009,.039,.84],[.013,.038,.62],
  [.016,.042,.82],[.02,.059,.96],[.023,.068,1.],
  [.027,.071,1.],[.032,.072,.82],[.036,.071,.95],
  [.032,.066,.82],[.029,.064,.65],[.025,.057,.53],[.024,.025,.37]],
  31,TAUPE,.009)
 turn(Vector3.ZERO,[
  [.031,.071,.72],[.032,.074,.89],[.035,.075,1.],
  [.037,.073,.94],[.037,.07,.97],[.034,.068,.73],[.031,.067,.67]],
  32,GOLD,.007)
 turn(Vector3.ZERO,[
  [.019,.032,.48],[.026,.043,.67],[.031,.045,.84],[.033,.043,.92],
  [.036,.04,.67],[.042,.038,.78],[.054,.04,.92],
  [.058,.044,.87],[.06,.045,.67],[.067,.043,.86],
  [.073,.042,.96],[.078,.039,1.],[.077,.035,.81],
  [.073,.033,.43],[.066,.02,.41]],
  24,BRONZE,.008)
 turn(Vector3.ZERO,[
  [.058,.044,.7],[.06,.046,.94],[.063,.046,1.],[.065,.043,.88]],
  28,GOLD,.007)

func lip(a:float)->float:
 return .004*sin(a*3.+phase)+.003*cos(a*5.-phase)+.008*cos(a+phase)+.0025*sin(a*9.-phase)

func width_at(a:float)->float:
 return radius*(1.+.019*cos(a*7.+phase)+.046*sin(a*3.-phase))

func drift(y:float)->Vector3:
 return lean*sin(PI*clampf((y-.068)/(height-.068),0.,1.))

func column():
 # Outward, upward, then down and inward to the liquid surface.
 # Two successive lips enclose a translucent tongue of old wax.
 var levels=[
  [.055,.0,.91,.31],[.072,.0,.96,.52],[.081,.0,1.,.73],
  [lerpf(.081,height-.048,.35),.0,1.013,.95],
  [lerpf(.081,height-.048,.71),.015,.986,.97],
  [height-.048,.21,.991,1.],[height-.024,.41,1.026,1.],
  [height-.012,.79,1.057,1.],[height-.006,.93,1.04,1.],
  [height+.0001,1.,.973,1.],[height+.002,1.,.895,1.],
  [height,.947,.803,.92],[height-.007,.612,.721,.84],
  [height-.012,.331,.69,.81],[height-.016,0.,.577,.66],
  [height-.017,0.,.003,.51]]
 var rings:=[]
 var grade:=PackedFloat32Array()
 for row in levels:
  var rim:=PackedVector3Array()
  for i in 43:
   var a:=TAU*i/43.
   var y:float=row[0]+lip(a)*row[1]
   var w:float=width_at(a)*row[2]
   rim.push_back(Vector3(w*cos(a),y,w*sin(a))+drift(y))
  grade.push_back(row[3])
  rings.append(rim)
 roll(rings,43,BEES,grade)
 turn(Vector3.UP*height,[
  [-.013,radius*.69,.52],[-.0137,radius*.58,.88],[-.0139,radius*.47,1.],
  [-.0141,radius*.12,.91],[-.0141,.0006,.86]],30,POOL,.024)

func runnel(a:float,run:float,w:float,bend:float):
 # Begin inside the lip. A widening, nearly round drop terminates
 # a shallow run. Several adjacent tongues can melt into one another.
 var crown:=height+lip(a)
 var distance:=maxf(.021,minf(crown-.074,run))
 var curves=[
  [1.,.084,.41,.78],[.982,.541,.44,.91],[.945,.857,.39,1.],
  [.874,1.,.27,1.],[.79,.89,.185,.93],
  [.643,.57,.04,.93],[.522,.496,.0,.92],
  [.326,.652,.031,1.],[.206,.85,.062,1.],
  [.1,1.04,.0,.99],[.053,1.08,-.21,1.],
  [.0,.832,-.45,.92],[-.018,.374,-.71,.81]]
 var rings:=[]
 var grade:=PackedFloat32Array()
 for row in curves:
  var t:float=row[0]
  var angle:=a+bend*(t+.223*sin(6.27*t))
  var e:=Vector3(cos(angle),0.,sin(angle))
  var s:=Vector3(-e.z,.0,e.x)
  var y:=crown-distance*t-.002
  var k:float=row[1]*w
  var centre:Vector3=(width_at(angle)+w*row[2])*e+drift(y)+Vector3.UP*y
  var rim:=PackedVector3Array()
  for j in 9:
   var q:=TAU*j/9.
   rim.push_back(centre+e*(cos(q)*k*(.72 if t<.77 else 1.))+s*(sin(q)*k))
  rings.push_back(rim)
  grade.push_back(row[3])
 roll(rings,9,TEAR,grade)

func spill(a:float,sz:float):
 # Hardened wax on the brass. Its footprint ends inside the drip tray.
 var foot:=Vector3(cos(a)*.049,.024,sin(a)*.049)
 var w:=minf(sz,.016)
 turn(foot,[[-.003,w*.74,.57],[.002,w,.63],[.005,w*.96,.81],
  [.008,w*.684,.9],[.0085,w*.37,1.],[.0087,.0004,1.]],19,SCALD,.21,.79)
 var s:=Vector3(-sin(a),0.,cos(a))
 for k in [-1.,1.]:
  turn(foot+k*w*s,[[.0001,w*.22,.64],[.002,w*.38,.91],[.004,w*.332,.94],
   [.005,.0003,1.]],11,SCALD,.14)

func pour(room,p:Vector3,h:float,finish:ShaderMaterial):
 phase=11.2*p.x+7.63*p.z
 hue=.5+.48*sin(p.z*3.3+p.x*4.+h*12.3)
 height=h
 radius=.028+.006*absf(sin(13.2*p.x+p.z))
 lean=Vector3(cos(phase),0.,sin(phase))*.0049
 holder()
 column()
 # Keep the same fourteen draws from the room's random stream. Other
 # props are placed after the light, including the next candle.
 for j in 7:
  var run:=randf_range(.018,.112)
  var seedling:=randf_range(.02,.039)
  var key:=phase+8.641*j
  var a:=j*2.571+phase+sin(key)*.319
  var length:float=run*(2.673 if j==0 else .743+.48*cos(key))
  var w:=seedling*(.192 if j<3 else .121)
  if j<4 or sin(key)<.47:runnel(a,length,w,.229*cos(key*.76))
  if j<2:
   runnel(a+w/radius*.928,length*.594,w*.665,-.16)
   spill(a,seedling*.441)
 var arrays:=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=points
 arrays[Mesh.ARRAY_NORMAL]=normals
 arrays[Mesh.ARRAY_TEX_UV]=tex
 arrays[Mesh.ARRAY_TEX_UV2]=tint
 arrays[Mesh.ARRAY_INDEX]=faces
 var stem:=MeshInstance3D.new()
 stem.mesh=ArrayMesh.new()
 stem.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 stem.position=p
 stem.material_override=finish
 room.add_child(stem)
