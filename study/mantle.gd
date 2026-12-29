extends RefCounted
# Vertices are stored once in the chair's local basis, with the measured
# shoulder profile and the fold at the rug already solved by tools/drape.
const CENTRE=Vector3(1.228,.02455,.815)
const ROCKER=Vector3(-3.168,.00297,2.698)
const ANGLE=.49
const WRAP=.824
const TURN=1.71
var width:int
var height:int
var pos:PackedVector3Array
var fibres=SurfaceTool.new()

func index(x,y):
 return clampi(y,0,height-1)*width+clampi(x,0,width-1)

func piping(a:Vector3,b:Vector3,side:Vector3,w:float,c:Color):
 var t=(b-a).normalized()
 var n=side.cross(t).normalized()
 if n.length_squared()<.25:n=Vector3.RIGHT
 var binormal=t.cross(n)
 var rim=[]
 for j in range(5):
  var angle=TAU*j/5.
  rim.append(n*cos(angle)+binormal*sin(angle))
 for j in range(5):
  var u=rim[j]
  var v=rim[(j+1)%5]
  for pt in [[a,u],[b,u],[b,v],[b,v],[a,v],[a,u]]:
   fibres.set_normal(pt[1])
   fibres.set_color(c)
   fibres.add_vertex(pt[0]+pt[1]*w)

func fringe(rough=false):
 var rng=RandomNumberGenerator.new()
 rng.seed=84816
 var linen=[Color("c0914a"),Color("bca56c"),Color("91703e"),Color("508189")]
 if rough:linen=[Color("927652"),Color("d6b686"),Color("c0a26e"),Color("6c7167")]
 for i in width:
  var center=pos[index(i,height-1)]
  var axis=center-pos[index(i,height-3)]
  var two=Vector3(rng.randf_range(-.006,.006),-.013,.003)+axis*.26
  var knot=center+two
  knot.y=maxf(knot.y,.007)
  if (knot-center).length()<.009:knot.z+=.009
  var cord=linen[i%4]
  piping(center,knot,Vector3.RIGHT,.0044,cord)
  for count in range(3):
   if rng.randf()<.133:continue
   var l=rng.randf_range(.039,.068) if rough else rng.randf_range(.053,.083)
   var foot=knot+Vector3(rng.randf_range(-.024,.024),-l,l*.39)
   if foot.y<.002:
    foot.z+=.013-.862*foot.y
    foot.y=rng.randf_range(.001,.005)
   var middle=knot.lerp(foot,.582)+Vector3(.006*rng.randf_range(-1.,1.),-.006,.002)
   middle.y=maxf(middle.y,.003)
   var shade=cord*rng.randf_range(.83,1.11)
   piping(knot,middle,Vector3.RIGHT,.0025,shade)
   piping(middle,foot,Vector3.RIGHT,.0018,shade)

func make(r,rough=false):
 var f=FileAccess.open("res://fireside.fold" if rough else "res://sky.fold",FileAccess.READ)
 width=f.get_32()
 height=f.get_32()
 var shape=Vector2i(35,66) if rough else Vector2i(47,123)
 assert(Vector2i(width,height)==shape and f.get_length()==8+width*height*12)
 var coords=f.get_buffer(width*height*12).to_float32_array()
 pos.resize(width*height)
 for i in pos.size():
  pos[i]=Vector3(coords[i*3],coords[i*3+1],coords[i*3+2])
 var cloth=SurfaceTool.new()
 cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
 fibres.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in height:
  for i in width:
   var k=index(i,j)
   var p=pos[k]
   var next=pos[index(i+1,j)]
   var last=pos[index(i-1,j)]
   var ahead=pos[index(i,j+1)]
   var behind=pos[index(i,j-1)]
   var u=next-last
   var v=ahead-behind
   var n=v.cross(u).normalized()
   var valley=n.dot(next+last+ahead+behind-p*4.)
   var soft=clampf(1.-valley*16.,.59,1.03)
   var grain=Vector2(i/float(width-1),j/float(height-1))
   cloth.set_uv(Vector2(grain.y,grain.x) if rough else grain)
   cloth.set_normal(n)
   cloth.set_color(Color(soft,soft,soft))
   cloth.add_vertex(p)
   if i in [0,width-1] and j<height-1:piping(p,ahead,u,.00254,Color("907344"))
   if j in [0,height-1] and i<width-1:piping(p,next,v,.00278,Color("9a8347"))
 for j in height-1:
  for i in width-1:
   var k=index(i,j)
   for id in [k,k+1,k+width,k+1,k+width+1,k+width]:cloth.add_index(id)
 fringe(rough)
 var fabric=ShaderMaterial.new()
 if rough:
  fabric.shader=preload("res://twill.gdshader")
  fabric.set_shader_parameter("thread",preload("res://quatrefoil_jacquard_fabric.jpg"))
  fabric.set_shader_parameter("plaid",preload("res://plaid.png"))
  fabric.set_shader_parameter("hearth",true)
 else:
  fabric.shader=preload("res://velvet.gdshader")
  fabric.set_shader_parameter("silk",preload("res://evenstar.png"))
  fabric.set_shader_parameter("weave",preload("res://quatrefoil_jacquard_fabric.jpg"))
 var hem=StandardMaterial3D.new()
 hem.vertex_color_use_as_albedo=true
 hem.vertex_color_is_srgb=true
 hem.roughness=.69
 hem.metallic=.204
 hem.cull_mode=BaseMaterial3D.CULL_DISABLED
 fibres.index()
 for pair in [[cloth,fabric],[fibres,hem]]:
  var part=MeshInstance3D.new()
  part.mesh=pair[0].commit()
  part.material_override=pair[1]
  if rough:
   part.transform=Transform3D(Basis(Vector3.UP,TURN).scaled(Vector3.ONE*WRAP),ROCKER)
  else:part.transform=Transform3D(Basis(Vector3.UP,ANGLE),CENTRE)
  r.add_child(part)
