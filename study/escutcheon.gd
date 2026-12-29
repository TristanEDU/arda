extends RefCounted
# Work from the fitted chest's own coordinates so the nails sit in their
# straps and the key is centred in the iron plate, even if it is moved.
var room
var t:Transform3D
var brass
var gold
var red
var black
var green

func stud(m,pos,size,angle=0.,kind="orb"):
 var b=Basis(Vector3.BACK,angle)
 var ob=room.put(m,t*pos,Vector3.ONE,kind)
 ob.transform=t*Transform3D(b*Basis.from_scale(size),pos)
 return ob

func bar(m,a,b,radius):
 return room.beam(m,t*a,t*b,radius*t.basis.x.length())

func chain(m,pts:PackedVector3Array,width,closed=true):
 for i in range(0 if closed else 1,pts.size()):
  bar(m,pts[i-1],pts[i],width)

func lockplate():
 # Two rows of driven nails. The bottom left strap has an old iron repair.
 for x in [-.426,-.209,.0,.209,.426]:
  for y in [.071,.217,.348]:
   if abs(x)<.01 and y>.18:continue
   var kind=black if y<.1 and x<-.205 else brass
   stud(kind,Vector3(x,y,.253),Vector3(.019,.019,.012))
   stud(gold,Vector3(x-.0006,y+.001,.258),Vector3(.008,.008,.006))
  var base=Vector3(x,.419,.259 if absf(x)<.08 else .254)
  stud(brass,base,Vector3(.04,.025,.014),.783)
  stud(gold,base+Vector3.BACK*.004,Vector3(.012,.012,.007))
 # Flared leaves and a chased bronze lip on the iron escutcheon.
 for i in 8:
  var a=i*PI/4
  var dir=Vector3(-sin(a),cos(a),0.)
  stud(brass,Vector3(0,.332,.259)+dir*.024,Vector3(.016,.044 if i%2==0 else .031,.012),a)
  stud(gold,Vector3(0,.332,.262)+dir*.028,Vector3(.008,.023,.008),a)
 var p=Vector3(0,.332,.263)
 for pair in [[brass,.028,.005],[gold,.024,.008],[black,.021,.009],[brass,.016,.01],[black,.009,.011]]:
  var axis=Vector3.BACK*pair[2]
  bar(pair[0],p+axis-Vector3.BACK*.005,p+axis,pair[1]*2)
 stud(black,Vector3(0,.320,.274),Vector3(.01,.019,.002),0.,"box")

func key():
 var o=Vector3(0,.332,.257)
 var z=Vector3.BACK
 bar(brass,o,o+z*.077,.011)
 for pair in [[.021,.016,.004],[.031,.013,.002],[.059,.014,.007],[.065,.018,.003],[.069,.015,.004]]:
  var a=o+z*pair[0]
  bar(gold,a,a+z*pair[2],pair[1])
 # A pierced, trefoil bow with a loose knot on one side.
 var lean=Vector3(.778,-.628,0.)
 for side in [-1,0,1]:
  var c=o+lean*.015*side+z*(.102 if !side else .087)
  var rim=PackedVector3Array()
  for i in 16:
   var a=TAU*i/16.
   rim.append(c+lean*(sin(a)*.013)+z*(cos(a)*.013))
  chain(gold,rim,.0047)
 stud(brass,o+z*.082,Vector3(.012,.012,.014))
 var knot=o+lean*.022+z*.095
 stud(red,knot,Vector3(.016,.012,.015),-.63)
 # The cords fall under gravity. The oval green stone keeps tension on
 # the plait, which slides through the old iron ring.
 var foot=knot+Vector3(-.004,-.088,-.003)
 for strand in 3:
  var braid=PackedVector3Array()
  for i in 36:
   var u=i/35.
   var a=u*TAU*3.+strand*TAU/3.
   var cord=knot.lerp(foot,u)
   braid.append(cord+Vector3(.0034*cos(a),0,.0034*sin(a)))
  chain(red if strand!=0 else gold,braid,.0035,false)
 stud(brass,foot,Vector3(.016,.019,.018))
 for i in [-1,1]:
  stud(gold,foot+Vector3.UP*.005*i,Vector3(.018,.003,.018))
 var stone=foot-Vector3.UP*.032
 for pair in [[brass,.05,.068,.013,.0],[gold,.044,.061,.013,.004],[black,.036,.056,.014,.007],[green,.031,.048,.019,.008]]:
  stud(pair[0],stone+z*pair[4],Vector3(pair[1],pair[2],pair[3]),-.12)
 for i in 8:
  var a=i*TAU/8.
  stud(gold,stone+Vector3(sin(a)*.019,cos(a)*.028,.012),Vector3.ONE*.0052)
 for side in [-1,1]:
  var axis=Vector3(side*.016,-.012,.0)
  stud(gold,stone+axis+Vector3(0,-.025,.0),Vector3(.007,.031,.007),side*-.26)
 stud(gold,stone+Vector3(0,-.042,.0),Vector3(.012,.02,.013))

func make(r,chest):
 room=r
 t=chest.get_child(0).global_transform
 brass=room.worked("c38336",.872)
 gold=room.worked("ffd489",.389)
 red=room.mat("a02721","brown_leather",.049)
 black=room.worked("392c27",1.18)
 green=room.mat("169873","quatrefoil_jacquard_fabric",.178,.24)
 lockplate()
 key()
 var finish=ShaderMaterial.new()
 finish.shader=preload("res://fieldkit.gdshader")
 finish.set_shader_parameter("leather",preload("res://brown_leather.jpg"))
 finish.set_shader_parameter("stamp",preload("res://meridian.png"))
 finish.set_shader_parameter("bird",preload("res://saddler.png"))
 preload("res://irradiance.gd").resting(finish,"coffer")
 finish.set_shader_parameter("ink",preload("res://stationery.png"))
 if !preload("res://carven.gd").new().build(r,"res://fieldkit.oak",finish,t):
  push_warning("Missing survey instruments. Keeping the plain coffer.")
