extends "res://herbalist.gd"
# A cutting of the hearth ivy has taken in a copper pan on the upper rail.
# Down here the draught dries the summer herbs between the beams.
const FLOWER=Color("ac83a1")
const DUSK=Color("603b59")
const LIGHT=Vector3(3.604,2.336,.638)

func trail(points,salt,thickness,growth):
 var course=Curve3D.new()
 course.bake_interval=.022
 for i in points.size():
  var tangent=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)])*.166
  course.add_point(points[i],-tangent,tangent)
 var width=thickness
 var length=course.get_baked_length()
 var last=points[0]
 var count=ceili(length/.048)
 for j in count:
  var t=(j+1.)/count
  var p=course.sample_baked(length*t)
  var twig=width*(1.-.032*t)
  rod(last,p,width,twig,Color("73653c"),5)
  last=p
  width=twig
  if j%11==7 and t>.58:continue
  var phase=2.46*j+salt
  var side=Vector3(cos(phase),.41*sin(phase*.77),sin(phase))
  var outward=Vector3(-.69,.0,-.72)
  var arm=(outward*.69+side)*fibre.randf_range(.027,.061)
  var bud=p+arm
  rod(p,bud,.0019,.0011,HERB)
  var blade=side*.678+outward*.21+Vector3.DOWN*(.56+.25*sin(phase*.6))
  var normal=outward+Vector3.UP*.51+side*.82
  var size=growth*fibre.randf_range(.089,.166)*(1.24-.626*t)
  var tint=fibre.randf_range(.82,1.25)
  garden.leaf(bud,blade,normal,size,fibre.randi_range(0,3),.15,tint)
  if j%4==0:
   var small=bud+outward*.016-side*.074
   rod(p,small,.0022,.0013,REED,3)
   garden.leaf(small,Vector3.DOWN-side*1.214,outward-side*.16,
    size*.716,4 if j%16==0 else 1,.17,tint*.94)

func basket(r,bronze,gold):
 var p=Vector3(4.479,3.932,-.519)
 for i in 6:
  var d=.172+.0148*i
  var m=gold if i==4 else bronze
  r.put(m,p+Vector3.UP*(.026*i),Vector3(d,.032,d),"rod")
 r.put(r.dark,p+Vector3.UP*.147,Vector3(.223,.013,.223),"rod")
 for side in [-1.,1.]:
  var a=p+Vector3(side*.089,.123,.058)
  var b=a+Vector3(side*.012,.204,.069)
  var c=b+Vector3.BACK*.17
  r.beam(bronze,a,b,.015)
  r.beam(gold,b,c,.013)
  r.beam(bronze,c,c+Vector3.DOWN*.126,.016)
 var root=p+Vector3.UP*.146
 trail([root,root+Vector3(-.131,.073,.028),
   Vector3(4.21,4.069,-.52),Vector3(4.117,3.864,-.48),
   Vector3(4.044,3.56,-.417),Vector3(4.121,3.262,-.528),
   Vector3(4.073,3.046,-.564),Vector3(4.163,2.875,-.491),
   Vector3(4.11,2.667,-.444),Vector3(4.19,2.376,-.385),
   Vector3(4.168,2.072,-.364),Vector3(4.256,1.776,-.438),
   Vector3(4.192,1.493,-.461),Vector3(4.254,1.133,-.409)],.34,.0082,1.26)
 trail([Vector3(4.117,3.864,-.48),Vector3(3.914,3.892,-.412),
   Vector3(3.881,3.74,-.393),Vector3(3.711,3.481,-.441),
   Vector3(3.699,3.244,-.471),Vector3(3.584,3.124,-.541)],2.13,.0054,.812)
 trail([root,root+Vector3(.112,.064,-.049),Vector3(4.722,4.084,-.523),
   Vector3(4.665,3.881,-.589),Vector3(4.696,3.631,-.528),
   Vector3(4.591,3.413,-.483),Vector3(4.641,3.172,-.529),
   Vector3(4.445,2.971,-.529),Vector3(4.431,2.718,-.461)],1.48,.0065,1.054)
 trail([Vector3(4.11,2.667,-.444),Vector3(4.02,2.626,-.363),
   Vector3(3.917,2.443,-.317),Vector3(3.867,2.332,-.25),
   Vector3(3.921,2.087,-.255),Vector3(3.874,1.916,-.228)],.871,.0056,.924)
 for i in 16:
  var a=Vector3(cos(i*2.4),fibre.randf_range(.31,1.66),sin(i*2.4))
  var stem=root+a*.086
  rod(root,stem,.0023,.0016,REED)
  garden.leaf(stem,a+Vector3.DOWN*.65,Vector3.UP+Vector3.FORWARD*.31,
    fibre.randf_range(.111,.196),i%4,.14,1.08)

func sheaf(x,z,tone,height):
 var tie=Vector3(x,2.592,z)
 var hook=Vector3(x,2.961,z)
 var top=hook+Vector3.DOWN*.118
 rod(hook,top,.0088,.007,Color("675148"),7)
 for side in [-1.,1.]:
  var a=tie+Vector3(.0,.0,.022*side)
  rod(top,a,.0034,.0031,LINEN,5)
 var old=tie+Vector3.RIGHT*.026
 for i in range(1,51):
  var a=i*TAU/13.
  var edge=tie+Vector3(cos(a)*.026,-.000448*i,sin(a)*.026)
  rod(old,edge,.0031,.0029,LINEN)
  old=edge
 var count=14 if tone==0 else 19
 for i in count:
  var a=i*2.4
  var around=Vector3(cos(a),.0,sin(a))
  var root=tie+around*(.02*sqrt((i+.41)/count))
  var last=root
  var length=height*fibre.randf_range(.61,1.1)
  var bow=fibre.randf_range(.018,.108)
  var shaft=HERB.lerp(REED,fibre.randf())
  rod(last+Vector3.UP*fibre.randf_range(.102,.167)-around*.009,root,.0019,.0025,shaft)
  for k in 6:
   var t=(k+1.)/6.
   var p=root+Vector3.DOWN*length*t+around*(bow*t*t*(1.81-.87*t))
   p.x+=.019*t*sin(i+t*3.122)
   rod(last,p,.0022-.0009*t,.0021-.0011*t,shaft)
   if k>0 and (tone==0 or k<4):
    var side=Vector3(cos(a+2.4*k),.0,sin(a+2.4*k))
    var bud=p+side*.018
    rod(p,bud,.0016,.0008,HERB,3)
    var axis=side*.714+Vector3.DOWN*(1.61-t*.81)
    var span=fibre.randf_range(.087,.159) if tone==0 else fibre.randf_range(.059,.118)
    garden.leaf(bud,axis,Vector3(-.382,.0,-1.),span,fibre.randi_range(21,24),.063,.677)
   last=p
  if tone==1:
   var stem=last+Vector3.DOWN*.133+around*.027
   rod(last,stem,.0015,.00053,shaft)
   var petal=FLOWER.lerp(DUSK,fibre.randf()*.77)
   for n in 21:
    var t=float(n)/21.
    var bud=Vector3(sin(a+n*2.4),0,cos(a+n*2.4))*(.0099-.005*t)
    var centre=last.lerp(stem,t)
    rod(centre,centre+bud,.00099,.0012,shaft,3)
    seed_case(centre+bud,fibre.randf_range(.004,.0074),petal.lerp(Color("b7a293"),fibre.randf()*.3))
  elif tone==2:flower(last,Vector3.DOWN*.068,i%5==3)

func lantern(r,bronze,gold):
 var p=LIGHT
 # The lower lamp is suspended clear of the horn's mouth and lens.
 var hook=Vector3(p.x,2.967,p.z)
 r.put(bronze,hook-Vector3.UP*.029,Vector3(.086,.019,.086),"rod")
 var start=hook-Vector3.UP*.023
 for j in 12:
  var axis=Vector3.RIGHT.rotated(Vector3.UP,PI*.5*j+.4)
  var old=start
  for k in range(1,11):
   var a=k*TAU/10.
   var end=start+Vector3.UP*(cos(a)-1.)*.022+axis*.012
   rod(old,end,.0034,.0032,Color("b08550"),5)
   old=end
  start.y-=.036
 var crown=p+Vector3.UP*.171
 rod(start,crown,.009,.013,Color("ab753d"),7)
 var amber=r.mat("f5b264","",.83,.174)
 r.put(amber,p,Vector3(.116,.169,.116),"rod")
 r.put(r.mat("ffdf9d","",1.56),p,Vector3(.123,.149,.123),"orb")
 for side in [-1.,1.]:
  for k in 6:
   var d=[.139,.159,.128,.085,.065,.032][k]
   r.put(gold if k in [0,2,5] else bronze,p+Vector3.UP*side*(.084+.0143*k),
    Vector3(d,.015,d),"rod")
  r.put(bronze,p+side*Vector3.UP*.169,Vector3(.036,.059,.036),"orb")
  for k in 8:
   var dir=Vector3(sin(k*PI*.25),0.,cos(k*PI*.25))
   var a=p+dir*.069
   var c=p+Vector3.UP*(side*.089)
   var b=c+dir*.073
   r.beam(bronze,a,b,.008)
   r.beam(gold,a+Vector3.UP*side*.013,c+.073*dir.rotated(Vector3.UP,.3927),.005)
   r.beam(gold,a+Vector3.UP*side*.013,c+.073*dir.rotated(Vector3.UP,-.3927),.005)
   r.put(gold,b,Vector3.ONE*.013,"orb")

func drift():
 # Dried leaves from the sheaves caught where the broom cannot turn.
 # Three from the open arch have blown as far as the fire tools.
 for place in [[3.613,2.706,.147,15,.113],[3.519,2.792,-.837,16,.139],
               [3.617,2.731,2.833,20,.16],[3.515,2.599,-1.73,19,.127],
               [3.437,2.641,.621,14,.084],[3.392,2.317,-2.199,16,.093],
               [3.407,2.599,.37,20,.114],[3.529,2.002,.605,13,.108],
               [3.35,2.209,-1.942,14,.064],[3.19,1.744,.167,19,.139],
               [3.279,1.688,-1.148,20,.139],[3.227,1.834,.391,16,.095],
               [2.977,2.489,2.369,16,.084],[2.88,2.598,2.861,19,.115],
               [2.943,2.716,-2.7,20,.134],[2.676,2.575,-1.223,16,.093],
               [-3.368,-1.71,1.67,20,.148],[-3.323,-1.683,-1.746,19,.108],
               [-3.147,-1.394,-2.228,16,.113],[-2.9,-.936,.533,20,.137],
               [-2.838,.659,2.514,20,.125],[-2.654,2.22,-1.747,16,.079]]:
  var dir=Vector3(cos(place[2]),.122,sin(place[2]))
  var p=Vector3(place[0],.0033,place[1])
  garden.leaf(p,dir,Vector3.UP,place[4],place[3],.0,fibre.randf_range(.43,.82))

func collect(room):
 garden=room.botany
 var saved=garden.rng.state
 fibre.seed=6955611
 garden.rng.seed=76104
 plant.begin(Mesh.PRIMITIVE_TRIANGLES)
 var bronze=room.worked("75503b",.836)
 var gilt=room.worked("edbe70",.59)
 basket(room,bronze,gilt)
 sheaf(3.142,.188,0,.383)
 sheaf(3.322,.188,1,.417)
 sheaf(2.971,1.575,2,.331)
 lantern(room,bronze,gilt)
 drift()
 var mat=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.roughness=.867
 var sprigs=MeshInstance3D.new()
 plant.index()
 sprigs.mesh=plant.commit()
 sprigs.material_override=mat
 room.add_child(sprigs)
 garden.rng.state=saved
