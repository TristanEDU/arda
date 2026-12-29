extends RefCounted
## Sweep the growth rings through the centreline of a branch or tendril.
var garden
var random=RandomNumberGenerator.new()
var bark=ShaderMaterial.new()
var points=PackedVector3Array()
var normal=PackedVector3Array()
var st=PackedVector2Array()
var col=PackedColorArray()
var triangles=PackedInt32Array()
var base
var rise

func prepare(botany,root,height,rng_seed):
 garden=botany
 base=root
 rise=height
 random.seed=rng_seed
 bark.shader=preload("res://rind.gdshader")
 bark.set_shader_parameter("wood",preload("res://tinder.png"))

func install(label,shadow=false):
 var surface=[]
 surface.resize(Mesh.ARRAY_MAX)
 surface[Mesh.ARRAY_VERTEX]=points
 surface[Mesh.ARRAY_NORMAL]=normal
 surface[Mesh.ARRAY_TEX_UV]=st
 surface[Mesh.ARRAY_COLOR]=col
 surface[Mesh.ARRAY_INDEX]=triangles
 var branchwork=MeshInstance3D.new()
 branchwork.name=label
 branchwork.mesh=ArrayMesh.new()
 branchwork.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface)
 branchwork.material_override=bark
 if !shadow:branchwork.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 garden.r.add_child(branchwork)

func rand(a,b):return random.randf_range(a,b)

# Each control point sits on the resulting curve, including every fork.
func stem(nodes,radii,rings,cuts):
 var prev_n=Vector3.RIGHT
 var prev=nodes[0]
 var offset=rand(.0,1.)
 var age=rand(.74,1.17)
 var width=maxf(.18,TAU*radii[0])
 var along=rand(.0,.5)
 for j in (nodes.size()-1)*cuts+1:
  var idx=mini(nodes.size()-2,j/cuts)
  var a=nodes[maxi(0,idx-1)]
  var b=nodes[idx]
  var c=nodes[idx+1]
  var d=nodes[mini(nodes.size()-1,idx+2)]
  var u=float(j-idx*cuts)/cuts
  var p=b.cubic_interpolate(c,a,d,u)
  var axis=b.cubic_interpolate(c,a,d,u-.03).direction_to(b.cubic_interpolate(c,a,d,u+.03))
  var across=prev_n-axis*axis.dot(prev_n)
  if across.length_squared()<.01:across=axis.cross(Vector3.BACK)
  across=across.normalized()
  var turn=axis.cross(across).normalized()
  var radius=lerpf(radii[idx],radii[idx+1],u)
  var lips=1.+.087*pow(1.-u,4.)
  along+=prev.distance_to(p)/(width*.86)
  for k in rings+1:
   var f=float(k)/rings
   var angle=TAU*(f+offset)
   var ridge=sin(angle*5.+along*.863)+.61*cos(angle*3.-along)
   var out=across*cos(angle)+turn*sin(angle)
   var radial=out+(.085*ridge)*(across*sin(angle)-turn*cos(angle))
   var height=clampf((p.y-base.y)/rise,.0,1.)
   points.append(p+out*radius*(lips+.069*ridge))
   normal.append(radial.normalized())
   st.append(Vector2(f,along))
   var young=1.-smoothstep(.003,.023,radius)
   col.append(Color(age*(.61+.31*height+.071*ridge),.56+.44*maxf(.0,out.y),young))
   if k and j:
    var v=points.size()-1
    var top=v-rings-1
    for n in [top-1,v-1,top,top,v-1,v]:triangles.append(n)
  prev_n=across
  prev=p
