extends RefCounted
# Blocks are cut in the tilted plane of the hood. Return the side faces into
# the core of the masonry. The middle is left free for a carved panel.
const WALL=Vector3(-4.076,3.142,0.)
const NORMAL=Vector3(.99820054,.05996401,0.)
const ACROSS=Vector3.FORWARD
const RISE=Vector3(-.05996401,.99820054,0.)
const CAVITY=.868
const PANEL=Vector2(1.688,1.477)
const HEART=Vector2(.0,.797)
var slabs=SurfaceTool.new()
var rng=RandomNumberGenerator.new()
var r

func pos(uv,d):
 return WALL+ACROSS*uv.x+RISE*uv.y+NORMAL*d

func tri(a,b,c,normal,tone):
 var points=[a,c,b] if (b-a).cross(c-a).dot(normal)>0. else [a,b,c]
 for p in points:
  slabs.set_normal(normal)
  slabs.set_color(tone)
  slabs.add_vertex(p)

func cut(poly,d,tone,depth=.612,pitch=.015):
 var centre=Vector2.ZERO
 for uv in poly:centre+=uv/float(poly.size())
 # Construct a true bevel of roughly constant width across cut courses.
 var inner=[]
 for j in poly.size():
  var uv=poly[j]
  var a=uv.direction_to(poly[j-1])
  var b=uv.direction_to(poly[(j+1)%poly.size()])
  var off=(a+b).normalized()/maxf(.59,(a+b).normalized().dot(a))
  inner.append((uv+off*pitch*rng.randf_range(.81,1.09)))
 var rings=[]
 for row in [[d-depth,0.,.22,.07],[d-pitch*1.7,0.,.26,.51],[d-pitch*.52,.321,.74,.775],[d,1.,.925,.96]]:
  var line=PackedVector3Array()
  for j in poly.size():
   line.append(pos(poly[j].lerp(inner[j],row[1]),row[0]+rng.randf_range(-.001,.001)))
  if rings:
   var prior=rings[-1]
   for j in poly.size():
    var i=(j+1)%poly.size()
    var a=prior[j]
    var b=prior[i]
    var n=(b-a).cross(line[i]-b).normalized()
    if n.dot(line[i]-pos(centre,d-pitch*3.))<0:n=-n
    var cc=Color(tone,row[2],row[3])
    tri(a,b,line[i],n,cc)
    tri(a,line[i],line[j],n,cc)
  rings.append(line)
 var face=rings[-1]
 for j in range(1,face.size()-1):
  tri(face[0],face[j],face[j+1],NORMAL,Color(tone,.428,.991))

func box(l,b,u,t,d,shade,depth=.612,pitch=.013):
 cut([Vector2(l,b),Vector2(u,b),Vector2(u,t),Vector2(l,t)],d,shade,depth,pitch)

func span(h):
 return 1.852-.342*h-.018*sin(3.3*h)

func courses():
 # Dark lime between the slabs. The top runs into the web of the vault,
 # with the central oak rib supported just above the crest of the carving.
 cut([Vector2(-1.849,-.024),Vector2(1.849,-.024),Vector2(1.052,2.338),Vector2(-1.052,2.338)],-.094,.018,.654,.008)
 for signum in [-1,1]:
  var heights=[.007,.296,.547,.815,1.078,1.338,1.601]
  for i in heights.size()-1:
   var a=heights[i]+.004
   var b=heights[i+1]-.004
   var left=CAVITY+.053
   var near=span(a)
   var far=span(b)
   var block=[Vector2(left,a),Vector2(near,a),Vector2(far,b),Vector2(left,b)]
   if i%2==0:
    var split=.63 if i==2 else .436
    var edgea=lerpf(left,near,split)
    var edgeb=edgea+.012*rng.randf_range(-1.,1.)
    var other=[Vector2(edgea+.005,a),block[1],block[2],Vector2(edgeb+.005,b)]
    block[1]=Vector2(edgea-.005,a)
    block[2]=Vector2(edgeb-.005,b)
    for j in other.size():other[j].x*=signum
    cut(other,rng.randf_range(-.047,.006),rng.randf_range(.24,.84))
   for j in block.size():block[j].x*=signum
   cut(block,rng.randf_range(-.031,-.012),rng.randf_range(.33,.735))
  for i in 4:
   var ymin=.391*i+.017
   var ymax=.391*(i+1)+.006
   var x=1.89-.342*ymin
   var y=1.89-.342*ymax
   var sizes=[Vector2(x-.105,ymin),Vector2(x+.051,ymin),Vector2(y+.051,ymax),Vector2(y-.105,ymax)]
   for j in sizes.size():sizes[j].x*=signum
   cut(sizes,.058,rng.randf_range(.585,.871),.25,.023)
  var centre=signum*.885
  box(centre-.042,.021,centre+.042,1.609,.029,.35,.295,.009)
 for i in 3:
  var a=1.601+i*.276
  var b=a+.269
  var l0=span(a)
  var l1=span(b)
  var join=.493 if i==0 else -.217
  cut([Vector2(-l0,a),Vector2(join,a),Vector2(join,b),Vector2(-l1,b)],-.019,.277)
  cut([Vector2(join+.008,a),Vector2(l0,a),Vector2(l1,b),Vector2(join+.008,b)],-.028,.511)
 box(-CAVITY,.005,CAVITY,1.61,.032,.084,.412,.018)
 box(-.964,.0,.964,.069,.097,.634,.255,.013)
 box(-1.,1.534,1.,1.603,.106,.627,.267,.013)
 box(-1.172,1.605,1.172,1.697,.04,.535,.225,.018)

func fillet():
 var brass=r.worked("b38a50",.87)
 var darker=r.worked("68452d",.544)
 for hand in [-1,1]:
  var h=.861*hand
  for j in range(3):
   var base=Vector2(h+.041*hand*j,.062)
   var head=Vector2(base.x,1.556)
   r.beam(brass if j==0 else darker,pos(base,.068),pos(head,.068),.029 if j!=1 else .066)
   for y in [.092,1.508]:
    r.beam(brass,pos(Vector2(base.x,y-.025),.068),pos(Vector2(base.x,y+.015),.068),.087 if j==1 else .052)
 for y in [.057,1.547]:
  r.beam(darker,pos(Vector2(-.918,y),.099),pos(Vector2(.918,y),.099),.019)

func springer():
 # The middle vault rib bears here, above the pointed arch.
 var dark=r.worked("704c32",.814)
 var light=r.worked("bc9766",.74)
 var basalt=r.mat("9f8975","medieval_blocks_03")
 var foot=Vector3(-3.999,4.736,0.)
 r.put(r.dark,foot+Vector3(-.166,.197,0.),Vector3(.317,.132,.403))
 for band in [[-.052,.025,.279,.312,dark],[-.025,.041,.404,.351,light],
  [.028,.078,.494,.448,basalt],[.079,.042,.532,.488,dark],[.113,.031,.574,.513,light],
  [.144,.046,.478,.452,basalt]]:
  var here=foot+Vector3(-.061,band[0],0.)
  r.put(band[4],here,Vector3(band[3],band[1],band[2]))
 for j in range(-3,4):
  var a=j*.442
  var n=Vector3(cos(a),0.,sin(a))
  var mid=foot+Vector3(-.052,.019,0.)+n*.214
  var acorn=r.put(dark,mid,Vector3(.043,.124,.057),"orb")
  acorn.quaternion=Quaternion(Vector3.UP,(Vector3.UP+n*.53).normalized())
  r.put(light,mid+n*.027+.022*Vector3.UP,Vector3.ONE*.033,"orb")
 # Light cast by the two pairs of mantel candles onto the stone above.
 for s in [-1,1]:
  var height=.096 if s<0 else .0
  r.light(Vector3(-3.749,2.634+height,s*1.497),"ffb561",2.744,.409 if s<0 else .274)

func set_panel():
 var plaque=MeshInstance3D.new()
 var front=QuadMesh.new()
 front.size=PANEL
 front.subdivide_width=94 if !r.cinema else 186
 front.subdivide_depth=85 if !r.cinema else 169
 plaque.mesh=front
 plaque.position=pos(HEART,.052)
 plaque.basis=Basis(ACROSS,RISE,NORMAL)
 plaque.extra_cull_margin=.09
 var m=ShaderMaterial.new()
 m.shader=preload("res://truce.gdshader")
 m.set_shader_parameter("panel",preload("res://truce.png"))
 m.set_shader_parameter("flakes",preload("res://mossy_rock.jpg"))
 plaque.material_override=m
 r.add_child(plaque)

func fit(room):
 r=room
 rng.seed=816272
 slabs.begin(Mesh.PRIMITIVE_TRIANGLES)
 courses()
 slabs.index()
 var m=ShaderMaterial.new()
 m.shader=preload("res://ashlar.gdshader")
 m.set_shader_parameter("limestone",preload("res://mossy_rock.jpg"))
 m.set_shader_parameter("hammer",preload("res://mossy_rock_normal.jpg"))
 m.set_shader_parameter("weather",preload("res://mossy_rock.jpg"))
 var hood=MeshInstance3D.new()
 hood.mesh=slabs.commit()
 hood.material_override=m
 r.add_child(hood)
 set_panel()
 fillet()
 springer()
