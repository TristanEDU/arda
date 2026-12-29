extends RefCounted
# Continuous banks behind every view through the rail. Cross sections rise
# from a channel below the water, run up the face and then level off.
var noise=FastNoiseLite.new()
var granite
var rng
var stones=[]
var piles=[]

func boulder(p,size,axis):
 var n=rng.randi_range(0,stones.size()-1)
 var basis=Basis(Vector3.UP,rng.randf_range(-PI,PI))
 basis=basis.rotated(axis,rng.randf_range(-.56,.69))
 var scale=Vector3(size*rng.randf_range(.76,1.03),size,size*rng.randf_range(.86,1.16))
 piles[n].append(Transform3D(basis*Basis.from_scale(scale),p))

func scatter(r):
 for n in stones.size():
  if piles[n].is_empty():continue
  var patch=MultiMeshInstance3D.new()
  patch.multimesh=MultiMesh.new()
  patch.multimesh.transform_format=MultiMesh.TRANSFORM_3D
  patch.multimesh.mesh=stones[n]
  patch.multimesh.instance_count=piles[n].size()
  for i in piles[n].size():patch.multimesh.set_instance_transform(i,piles[n][i])
  patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  r.add_child(patch)

func channel(z):
 return .923*sin(z*.189+1.75)+.73*sin(z*.328+.6)

func rim(s,z):
 return -7.26+.147*(-z-9.)+.59*sin(z*.47+s)+1.84*noise.get_noise_2d(z,s*3.)

func ledge(s,z):
 return 6.38+.158*(-z-10.)+channel(z)*s+1.11*noise.get_noise_2d(z*.39,s*6.)

func point(s,z,u):
 var t=minf(1.,u*1.45)
 var cliff=pow(t,1.66)
 var shelf=smoothstep(.4,1.,u)
 var y=lerpf(-27.45,rim(s,z),t)
 var m=noise.get_noise_2d(z*1.6,s*(y+z*.621))
 var o=noise.get_noise_2d((z+y*.41)*3.,(y*.83-z*.092)*2.9)
 var b=noise.get_noise_2d((z+y*.08)*.76,s*(y+z*.497)*1.591)
 var toe=3.18+s*channel(z)+.033*(-z-8.)
 var top=ledge(s,z)
 # The gorge flares out where two streams descend, revealing the lower arch.
 var bend=smoothstep(21.,33.,-z)*(1.-smoothstep(38.,51.,-z))
 top+=bend*3.473
 toe+=bend*2.879
 var x=s*(lerpf(toe,top,cliff)+13.*maxf(0.,u-.683)*3.23)
 var crest=1.34*m+.401*o+1.12*b+sin(y*2.2+z*.37)*.106
 # Scour the inside bank as well as the rock sill. Projecting stones
 # on the near shore would otherwise cut through the airborne water.
 var scour=smoothstep(23.79,32.48,-z)*(1.-smoothstep(37.3,44.89,-z))
 x+=s*(crest+scour*3.183*(1.-smoothstep(.461,.789,u)))
 y+=m*.684+.33*o+.52*b+shelf*(u-.68)*5.
 return Vector3(x,y,z+.397*b+.27*o)

func anchor(s,z,u):
 # Interpolate on the same triangles that are drawn. Sampling noise again
 # between vertices can leave a boulder hovering over a sharp ridge.
 var a=(4.-z)/.643
 var b=u*64.
 var x=floorf(a)
 var y=floorf(b)
 var f=a-x
 var h=b-y
 var z0=4.-x*.643
 var p=point(s,z0-.643,y/64.)
 var q=point(s,z0,(y+1.)/64.)
 if f+h<=1.:return point(s,z0,y/64.)*(1.-f-h)+p*f+q*h
 return point(s,z0-.643,(y+1.)/64.)*(f+h-1.)+p*(1.-h)+q*(1.-f)

func bank(r,s):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var steps=129
 var width=65
 for row in steps:
  var z=4.-float(row)*.643
  for i in width:
   var u=float(i)/(width-1.)
   var p=point(s,z,u)
   var damp=clampf((p.y+25.)*.071,.0,1.)
   var age=clampf(.09+.68*noise.get_noise_2d(p.z*.19,p.y*.52)+smoothstep(.48,.91,u),.0,.96)
   var tint=Color("8e8a84").lerp(Color("e6d7b3"),damp).lerp(Color("80915d"),age)
   st.set_color(tint)
   st.set_uv(Vector2(z*.129,u*3.1))
   st.add_vertex(p)
 for i in steps-1:
  for j in width-1:
   var corner=i*width+j
   for idx in [0,1,width,width,1,width+1] if s>0 else [0,width,1,width,width+1,1]:
    st.add_index(corner+idx)
 st.generate_normals()
 st.generate_tangents()
 var mesh=MeshInstance3D.new()
 mesh.mesh=st.commit()
 mesh.material_override=granite
 mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 r.add_child(mesh)

func wall(lip,front,outward,h,span):
 var n=noise.get_noise_2d(span*1.73,h*33.42+lip.x)
 var detail=noise.get_noise_2d(span*5.61,h*97.5)
 var ground=.19+h*2.23+.39*n+.21*detail
 var pocket=smoothstep(1.7,4.5,span)
 var projection=ground+1.81*pocket-2.18*(1.-smoothstep(-3.61,-1.79,span))
 # Leave a wet hollow behind the falling sheet. The projecting
 # rocks at the edge of the lip stay above the spray.
 projection-=1.876*(1.-smoothstep(1.689,3.57,absf(span)))*smoothstep(.0,.221,h)
 var y=-.39-h*21.63+.31*n+.337*detail-smoothstep(2.1,5.7,span)*1.14
 return lip+outward*span+front*projection+Vector3.UP*y

func outcrop(r,side,lip,front,across):
 var surface=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in 57:
  for k in 37:
   var height=j/56.
   var spread=(float(k)/36.)*11.11-3.9
   var p=wall(lip,front,across,height,spread)
   surface.set_uv(Vector2(height*8.,spread*.41))
   surface.set_color(Color("888e87").lerp(Color("56644b"),smoothstep(1.,3.,spread)))
   surface.add_vertex(p)
   if k*j==0:continue
   var a=j*37+k
   for idx in [a,a-37,a-1,a-1,a-37,a-38] if side>0 else [a,a-1,a-37,a-1,a-38,a-37]:
    surface.add_index(idx)
 surface.generate_normals()
 surface.generate_tangents()
 var mesh=MeshInstance3D.new()
 mesh.mesh=surface.commit()
 mesh.material_override=granite
 mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 r.add_child(mesh)

func abutments(r,plants,grove):
 # A continuous scarp under the stone head race. Project outcrops into the
 # rock face instead of scattering unsupported boulders among the streams.
 var random=RandomNumberGenerator.new()
 random.seed=40362
 for side in [-1.,1.]:
  var pitch=-.803*side
  var front=Vector3.BACK.rotated(Vector3.UP,pitch)
  var across=Vector3.RIGHT.rotated(Vector3.UP,pitch)*side
  var lip=Vector3(9.84*side,-3.75,-36.668)
  r.mould.fit(r,"scarp%d"%int(side),get_script(),[granite],outcrop.bind(r,side,lip,front,across))
  for row in 18:
   var h=.047+float(row)/18.7
   for k in 6:
    var offset=random.randf_range(-2.,5.95)
    var size=random.randf_range(.47,1.86)
    var p=wall(lip,front,across,h,offset)
    boulder(p-front*.345*size,size,across)
  for n in 16:
   var spread=3.31+random.randf_range(.0,3.37)
   var p=wall(lip,front,across,.0,spread)-front*random.randf_range(.44,1.76)
   grove.tree(p-Vector3.UP*.269,random.randf_range(1.44,4.69))
  # A small stand on either side of the far bend prevents the upstream
  # stretch of river ending in a straight line against the mountains.
  for j in 6:
   var p=Vector3((4.75+j*4.11)*side,-26.72,-62.47-j*1.31)
   if side>0:p.z-=6.87
   plants.prop("mountainside",p,17.79+j*1.86,.651*side+j*.263)
  for k in 30:
   var x=side*random.randf_range(.86,13.41)
   var p=Vector3(x,-14.3+.391*absf(x),-62.1-random.randf_range(0.,6.48))
   if side>0:p.z-=6.87
   grove.tree(p,random.randf_range(1.87,6.13))
 # The broken, upstream sill runs behind the large bridge.
 for i in 25:
  var x=float(i-12)*.79
  var p=Vector3(x,-25.1+random.randf_range(-.3,.58),-54.4+sin(x*.43)*1.92)
  boulder(p,random.randf_range(1.27,3.781),Vector3.RIGHT)

func carve(r,plants,source):
 rng=source
 noise.seed=10391
 noise.frequency=.383
 noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
 noise.fractal_octaves=3
 granite=r.mat("eeeeea","mossy_rock").duplicate()
 granite.vertex_color_use_as_albedo=true
 granite.cull_mode=BaseMaterial3D.CULL_DISABLED
 granite.uv1_scale=Vector3.ONE*.162
 granite.normal_scale=1.107
 var bank_meshes="stones" if r.cinema else "stones-low"
 var source_rocks=load("res://props/rock_moss_set_01/"+bank_meshes+".gltf").instantiate()
 for ob in source_rocks.find_children("*","MeshInstance3D",true,false):
  stones.append(ob.mesh)
  piles.append([])
 source_rocks.free()
 assert(stones.size()==6)
 var grove=preload("res://evergreen.gd").new()
 grove.material=r.air.breeze
 for s in [-1.,1.]:
  r.mould.fit(r,"bank%d"%int(s),get_script(),[granite],bank.bind(r,s))
  for i in 141:
   var z=-rng.randf_range(9.76,64.)
   var floor=anchor(s,z,rng.randf_range(.705,.89))-Vector3.UP*rng.randf_range(.11,1.52)
   var height=rng.randf_range(1.43,4.67)
   if i%4==2:height*=1.64
   if z> -37. and absf(floor.x)<14.:height*=.63
   grove.tree(floor,height)
  for i in 117:
   var z=-rng.randf_range(8.1,46.17)
   var p=anchor(s,z,rng.randf_range(.06,.693))
   var h=rng.randf_range(.573,1.811)
   boulder(p+Vector3(.255*s,-.101,0)*h,h,Vector3.BACK)
  for i in 7:
   var z= -10.3-float(i)*2.148
   var p=anchor(s,z,rng.randf_range(.636,.714))
   plants.prop("shrub_01",p-Vector3.UP*.231,rng.randf_range(.79,1.57),rng.randf_range(-PI,PI))
  for i in 73:
   var z=-rng.randf_range(7.,37.)
   var rock=Vector3(s*rng.randf_range(1.64,4.31)+channel(z),-24.514,z)
   boulder(rock,rng.randf_range(.319,1.276),Vector3.RIGHT)
 abutments(r,plants,grove)
 scatter(r)
 grove.finish(r)
