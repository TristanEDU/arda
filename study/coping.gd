extends RefCounted
# One continuous moulding per block. End bevels and a lowered core at the
# mortar joint keep the silhouette intact when the eye passes the rail.
const PROFILE=[
 [-.094,.874],[-.117,.881],[-.118,.901],[-.127,.91],[-.139,.922],
 [-.143,.938],[-.143,1.019],[-.149,1.028],[-.151,1.042],
 [-.146,1.056],[-.134,1.065],[-.119,1.069],[-.062,1.071],
 [.0,1.072],[.062,1.071],[.119,1.069],[.134,1.065],[.146,1.056],
 [.151,1.042],[.149,1.028],[.143,1.019],[.143,.938],[.139,.922],
 [.127,.91],[.118,.901],[.117,.881],[.094,.874],[-.094,.874]]
var room
var rng=RandomNumberGenerator.new()
var vertices=PackedVector3Array()
var normals=PackedVector3Array()
var coords=PackedVector2Array()
var tints=PackedColorArray()
var faces=PackedInt32Array()
var colour
var axis
var front
var origin
var centre
var turn
var grain

func begin(r):
 room=r
 rng.seed=7501
 colour=ShaderMaterial.new()
 colour.shader=preload("res://coping.gdshader")
 colour.set_shader_parameter("limestone",preload("res://coping.png"))
 r.air.coping=colour

func point(j):
 var p=PROFILE[j]
 return Vector2(p[0],p[1])

func normal(j,edge):
 var n=Vector2.ZERO
 if j>0:n+=((point(j)-point(j-1)).normalized())
 if j<PROFILE.size()-1:n+=((point(j+1)-point(j)).normalized())
 return (Vector3.UP*n.x-front*n.y+axis*edge).normalized()

func vertex(p,n,st,dye):
 vertices.append(p)
 normals.append(n)
 coords.append(st)
 tints.append(dye)

func section(u,index,edge,tint,wear,chip):
 var pairs=PackedVector3Array()
 for j in PROFILE.size():
  var p=point(j)
  var corner=smoothstep(.081,.152,absf(p.x))*smoothstep(.921,1.042,p.y)
  var nick=corner*chip[0 if p.x<0. else 1]
  var end=Vector2(p.x,p.y-.979).normalized()*absf(edge)*.0083
  var x=p.x-signf(p.x)*nick-end.x
  var y=p.y-nick*.85-end.y+wear
  var world=origin+axis*u+front*x+Vector3.UP*y
  pairs.append(world)
  for step in [0,1]:
   var side=j+step-1
   if side<0 or side>=PROFILE.size()-1:continue
   var band=2 if side in [4,5,6,19,20,21] else (1 if centre and side>=9 and side<17 else 0)
   var v=clampf((p.x+.147)/.294,.031,.969)
   var s=lerpf(.011,.989,index)
   if turn<0.:
    s=1.-s
    v=1.-v
   if band==0:s=grain.x+s*grain.y
   if band==2:
    s=index*2.
    v=clampf((1.028-p.y)/.106,.037,.973)
   elif side<9 or side>=17:
    v=.122+absf(p.y-.968)*6.1
   var shade=tint*lerpf(.532,1.,smoothstep(.876,.919,p.y))*lerpf(.71,1.,1.-absf(edge))
   vertex(world,normal(j,edge),Vector2(s,(band+v)/3.),Color(shade,float(band)*.5,smoothstep(.946,1.042,p.y),1.))
 return pairs

func end_face(pairs,signum):
 var n=axis*signum
 for j in range(1,pairs.size()-1):
  var center=pairs[0].lerp(pairs[PROFILE.size()-2],.5)+Vector3.UP*.079
  var mark=vertices.size()
  for p in [center,pairs[j-1],pairs[j]]:
   var uv=Vector2(.48+front.dot(p-center)*.67,.173-(p.y-center.y)*.878)
   vertex(p,n,uv,Color(.47,.0,.0))
  if signum>0.:faces.append_array(PackedInt32Array([mark,mark+1,mark+2]))
  else:faces.append_array(PackedInt32Array([mark+2,mark+1,mark]))

func block(start,stop):
 var weather=rng.randf_range(.004,.012)
 var tint=rng.randf_range(.743,.921)
 turn=1. if centre or rng.randf()>.5 else -1.
 var notches=[]
 for i in range(8):
  notches.append([rng.randf_range(.016,.989),rng.randf_range(.007,.068),
   rng.randf_range(.003,.024),rng.randi_range(0,1)])
 var prev=0
 var roll=rng.randf_range(0.,TAU)
 var width=.795+.189*absf(sin(roll))
 grain=Vector2((1.-width)*absf(cos(5.*roll)),width)
 for j in range(57):
  var t=.011+.978*(float(j)-1.)/54.
  var bevel=0.
  if j==0:bevel=-1.;t=.0
  elif j==56:bevel=1.;t=1.
  var x=lerpf(start,stop,t)
  var chip=[.0,.0]
  for mark in notches:
   var cut=maxf(.0,1.-absf(mark[0]-t)/mark[1])
   chip[mark[3]]+=cut*mark[2]
  var wear=.0013*sin(6.4*t+roll)+.00068*sin(18.*x+roll)-weather*.221
  var first=vertices.size()
  var list=section(x,t,bevel,tint,wear,chip)
  if j>0:
   for row in PROFILE.size()-1:
    var a=first+2*row
    var b=prev+2*row
    faces.append_array(PackedInt32Array([b,a,a+1,b,a+1,b+1]))
  prev=first
  if j==0 or j==56:end_face(list,bevel)

func rail(mid,direction,length):
 origin=mid
 axis=direction
 front=axis.cross(Vector3.UP)
 var seams=[-4.,-2.93,-1.776,-.643,.643,1.754,2.974,4.] if length>4. else [-length*.5,-.489,.467,length*.5]
 var along=Vector3(absf(axis.x),0,absf(axis.z))
 var deep=Vector3(1.,0.,1.)-along
 room.put(room.rock,origin+Vector3.UP*.962,along*length+Vector3.UP*.168+deep*.258)
 for i in range(1,seams.size()):
  centre=length>4. and i==4
  block(seams[i-1]+.003,seams[i]-.003)

func close():
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=vertices
 arrays[Mesh.ARRAY_NORMAL]=normals
 arrays[Mesh.ARRAY_COLOR]=tints
 arrays[Mesh.ARRAY_TEX_UV]=coords
 arrays[Mesh.ARRAY_INDEX]=faces
 var ob=MeshInstance3D.new()
 ob.mesh=ArrayMesh.new()
 ob.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 ob.material_override=colour
 room.add_child(ob)
