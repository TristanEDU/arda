extends RefCounted
# Floor, fingertips, loose leaves and boots use one description of the pile.
const Stair=preload("res://stairs.gd")
const X=2.53
const Z=4.115
const MID=.36
const FAULT=Vector2(-1.305,2.935)
const ASH=Vector2(-2.237,.835)
var vertices=PackedVector3Array()
var uv=PackedVector2Array()
var dye=PackedColorArray()
var normals=PackedVector3Array()
var indices=PackedInt32Array()

static func drift(z):
 return .012*cos(1.32*z)+.009*sin(3.11*z+.46)+.002*sin(12.775*z)

static func skew(x):
 return .013*sin(x*1.983)-.008*sin(x*3.24+.44)+.004*cos(14.53*x)

static func inside(p):
 if p.y>2.45 or Stair.region(p)!=Stair.STUDY:return false
 var x=p.x-drift(p.z)
 return absf(x)<=X and absf(p.z-MID-skew(x))<=Z

# Gradual compression on the path in from the large doors, the way around
# either end of the writing desk, and along the front of the two tables.
static func wear(x,z):
 var entering=(1.-smoothstep(.074,.791,absf(x-.118*sin(z*1.64)+.163)))*smoothstep(.24,.981,z)
 var aisle=absf(x)-2.26
 var detour=absf(aisle+.39*maxf(.0,z-1.27)+.41*maxf(.0,-z-2.))
 var side=(1.-smoothstep(.036,.587,detour))*(1.-smoothstep(2.55,4.45,absf(z)))
 var outside=(1.-smoothstep(.18,.73,absf(x-.174)))*(1.-smoothstep(-3.79,-1.598,z))
 var crossing=(1.-smoothstep(.01,.568,absf(z+2.39+.165*sin(x*2.082))))*(1.-smoothstep(1.861,3.34,absf(x)))
 return maxf(maxf(entering,.893*side),maxf(outside,crossing*.7))

static func pile(x,z,traffic):
 var edge=minf(X-absf(x),Z-absf(z-MID))
 var lip=1.-smoothstep(0.,.197,edge)
 var threads=sin(x*3.16+.91*cos(1.793*z))*sin(z*4.987+2.74*x)
 var wave=.0009*threads+.0027*lip*(.67*cos(3.*z+x*2.07)+.64*sin(4.48*x-3.*z))
 var bump=.021*exp(-pow((x+2.535+.062*abs(z-3.08))/.12,2.)-pow((z-3.03)/.48,2.))
 var fin=.051*exp(-pow((x+2.545)/.244,2.)-pow((z+3.78)/.328,2.))
 var curl=.024*exp(-pow((x-.491)/.363,2.)-pow((z-4.516)/.143,2.))
 var fold=.014*exp(-pow((x+2.524)/.422,2.)-pow((z-.31*x-1.7)/.1,2.))
 var edge_drop=.0056*(1.-smoothstep(.0,.016,edge))
 return .024+.0016*lip+wave+bump+fin+curl+fold-.0034*traffic-edge_drop

static func level(p):
 if !inside(p):return .0025
 var x=p.x-drift(p.z)
 var z=p.z-skew(x)
 return pile(x,z,wear(x,z))

static func coordinate(x,z):
 return Vector3(x+drift(z),pile(x,z,wear(x,z)),z+skew(x))

func span(r,n):
 var line=PackedFloat32Array()
 for v in [.0,.005,.017,.041,.089,.14]:line.append(v-r)
 for i in range(1,n):
  line.append((2.*i/n-1.)*(r-.14))
 for v in [.14,.089,.041,.017,.005,.0]:line.append(r-v)
 return line

func quad(i,j,k,l):
 indices.append(i);indices.append(j);indices.append(k)
 indices.append(i);indices.append(k);indices.append(l)

func bind(edge):
 var last=-1
 var prev=-1
 for i in edge:
  var old=vertices[i]
  var radial=Vector3(old.x,0.,old.z-MID).normalized()
  var p=old-radial*.006
  p.y=.004
  var id=vertices.size()
  vertices.append(p)
  normals.append(radial)
  dye.append(Color(.03,.46,.0,1.))
  uv.append(uv[i])
  if last>=0:quad(prev,i,id,last)
  prev=i;last=id

func fit(room,crop):
 var xx=span(X,74)
 var zz=span(Z,118)
 var count=xx.size()
 for j in zz.size():
  var z=zz[j]+MID
  for i in xx.size():
   var x=xx[i]
   var v=Vector2((x+X)/5.06,(z+Z-MID)/8.23)
   var traffic=wear(x,z)
   var edge=minf(X-absf(x),Z-absf(z-MID))
   vertices.append(Vector3(x+drift(z),pile(x,z,traffic),z+skew(x)))
   dye.append(Color(traffic,1.,1.-smoothstep(.0,.046,edge),1.))
   uv.append(crop.position+v*crop.size)
   if i>0 and j>0:
    var k=j*count+i
    quad(k-count-1,k-count,k,k-1)
 for j in zz.size():
  for i in xx.size():
   var k=j*count+i
   var dx=vertices[k+int(i<count-1)]-vertices[k-int(i>0)]
   var dz=vertices[k+count*int(j<zz.size()-1)]-vertices[k-count*int(j>0)]
   normals.append(dz.cross(dx).normalized())
 var size=vertices.size()
 bind(range(count))
 bind(range(size-count,size))
 bind(range(0,size,count))
 bind(range(count-1,size,count))
 var arr=[]
 arr.resize(Mesh.ARRAY_MAX)
 arr[Mesh.ARRAY_VERTEX]=vertices
 arr[Mesh.ARRAY_NORMAL]=normals
 arr[Mesh.ARRAY_TEX_UV]=uv
 arr[Mesh.ARRAY_COLOR]=dye
 arr[Mesh.ARRAY_INDEX]=indices
 var carpet=MeshInstance3D.new()
 var cloth=ShaderMaterial.new()
 cloth.shader=preload("res://pile.gdshader")
 preload("res://irradiance.gd").resting(cloth,"ground")
 preload("res://irradiance.gd").resting(cloth,"passage","passage","tracked")
 cloth.set_shader_parameter("dye",preload("res://heritage/445311.jpg"))
 cloth.set_shader_parameter("tufts",preload("res://nap.png"))
 cloth.set_shader_parameter("wear",preload("res://mossy_rock.jpg"))
 cloth.set_shader_parameter("repair",FAULT)
 cloth.set_shader_parameter("burn",ASH)
 carpet.mesh=ArrayMesh.new()
 carpet.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
 carpet.material_override=cloth
 room.add_child(carpet)

var fibres=SurfaceTool.new()
func yarn(points,width,shade):
 # Three points across each ply roll the light over it. The crown and
 # shaded underside follow the actual curve, including where a thread bends.
 var last=[]
 for i in points.size():
  var p=points[i]
  var line=(points[mini(i+1,points.size()-1)]-points[maxi(0,i-1)]).normalized()
  var side=Vector3.UP.cross(line).normalized()
  var up=line.cross(side).normalized()
  var w=width[i]
  var row=[[p-side*w,up*.58-side*.815,shade*.714],
    [p+up*w*.691,up,shade],
    [p+side*w,up*.58+side*.815,shade*.716]]
  if i>0:
   for k in 2:
    for pt in [last[k],last[k+1],row[k+1],last[k],row[k+1],row[k]]:
     fibres.set_normal(pt[1])
     fibres.set_color(pt[2])
     fibres.add_vertex(pt[0])
  last=row

func tassels(room):
 fibres.begin(Mesh.PRIMITIVE_TRIANGLES)
 var twine=[Color("ab875f").srgb_to_linear(),Color("90715b").srgb_to_linear(),Color("725540").srgb_to_linear()]
 var hand=RandomNumberGenerator.new()
 hand.seed=323
 for i in 204:
  var x=-2.5+i*.02469
  if randf()<.14:continue
  for side in [-1,1]:
   var root=coordinate(x,MID+side*(Z-.026))
   var sway=randf_range(-.024,.024)
   var length=randf_range(.052,.135)
   var color=twine[hand.randi_range(0,2)]
   var tied=root+Vector3(.167*sway,-.004,.042*side)
   var tucked=root-Vector3(0.,.001,.005*side)
   var neck=root.lerp(tied,.754)
   yarn([tucked,root.lerp(tied,.464),neck,tied],[.0074,.0089,.0051,.0064],color*.815)
   var cross_thread=Vector3(.0089,.0027,.0029)
   yarn([neck-cross_thread,neck+Vector3.UP*.005,neck+cross_thread],[.0029,.0048,.0039],color*.922)
   var tip=root+Vector3(sway,.0,(length+.006)*side)
   var bend=hand.randf_range(-.021,.021)
   var strands=1 if i%7==1 else 3
   for k in strands:
    var twist=hand.randf_range(.5,1.4)
    var t=float(k-1)
    var reach=tip+Vector3(.011*t*twist,0.,hand.randf_range(-.012,.006))
    reach.y=.0046
    var toe=tied.lerp(reach,.616)+Vector3(bend*.83,.001-twist*.004,.004*t)
    toe.y=maxf(.0043,toe.y)
    var cross_at=tied.lerp(toe,.4)+Vector3(t*twist*-.003,.0013*t,.0)
    yarn([tied,cross_at,toe,reach],[.0043,.0046,.0039,.0016],color*(.897+.18*t))
 # The older scar was repaired with uneven lengths of whatever was at hand.
 for i in 33:
  var x=(i-16)*.0095+hand.randf_range(-.002,.003)
  var reach=sqrt(maxf(.0,1.-x*x/.025))
  if i in [5,7,26]:continue
  var y=-.291*x
  var w=.049*reach+hand.randf_range(-.008,.006)
  var offset=hand.randf_range(-.016,.013)
  var p=coordinate(FAULT.x+x-.004,FAULT.y+y+w)
  var q=coordinate(FAULT.x+x+offset,FAULT.y+y-w)
  var crown=p.lerp(q,.517)+Vector3(.002,.0031,.002)
  var thread=twine[hand.randi_range(0,2)]*.639
  yarn([p,p.lerp(crown,.385)+Vector3.UP*.002,crown,q],[.001,.0022,.0023,.0018],thread)
  if i in [4,8,22,25,29]:
   var tail=q+Vector3(-.012,.002,-.037)
   yarn([crown,q+Vector3.UP*.0022,tail+Vector3(.0,.003,.01),tail],[.0018,.0023,.0021,.0008],thread)
 var ends=MeshInstance3D.new()
 fibres.index()
 ends.mesh=fibres.commit()
 var flax=StandardMaterial3D.new()
 flax.vertex_color_use_as_albedo=true
 flax.roughness=.962
 flax.cull_mode=BaseMaterial3D.CULL_DISABLED
 ends.material_override=flax
 ends.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 room.add_child(ends)
