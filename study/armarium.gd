extends RefCounted
# A working group of places on two shelves, with knotted sleeves and
# a little painted view that the owner carried over the pass.
const BACK=Vector3(5.3,0.,-1.36)
const FRAME=Basis(Vector3.BACK,Vector3.UP,Vector3.LEFT)
const FIGURES=[
 ["Work","Writing case",Vector3(.019,1.421,.451),.212],
 ["Downloads","Incoming letters",Vector3(.711,1.394,.436),.218],
 ["Documents","Deeds",Vector3(-.675,1.441,.427),.222],
 ["Pictures","Kingfisher",Vector3(-.366,1.923,.421),.167],
 ["Music","Harp",Vector3(.406,1.899,.447),.167]]
var r
var controls=[]
var shown=0
var gilt
var brass
var ivory
var vellum
var red
var cord
var teal
var dark
var bronze
var boxwood
var jet
var paint={}
var anchor=BACK
var basis=FRAME
var rng=RandomNumberGenerator.new()

func pt(p):return anchor+basis*p

func block(mat,p,s,rot=Basis.IDENTITY,shape="box"):
 var m=r.put(mat,pt(p),s,shape)
 m.basis=basis*rot*Basis.from_scale(s)
 return m

func beam(mat,a,b,radius):
 return r.beam(mat,pt(a),pt(b),radius)

func oval(mat,p,s):return block(mat,p,s,Basis.IDENTITY,"orb")

func coin(mat,p,d,h,axis=Vector3.BACK):
 return block(mat,p,Vector3(d,h,d),Basis(Quaternion(Vector3.UP,axis.normalized())),"rod")

func path(mat,a,b,c,width,n=11):
 var last=a
 for j in range(1,n+1):
  var t=j/float(n)
  var p=a.lerp(b,t).lerp(b.lerp(c,t),t)
  beam(mat,last,p,width)
  last=p

func image(pic,p,size,portion=Rect2(0.,0.,1.,1.)):
 var key=[pic,portion]
 if !paint.has(key):
  var m=StandardMaterial3D.new()
  m.albedo_texture=pic
  m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
  m.uv1_scale=Vector3(portion.size.x,portion.size.y,1.)
  m.uv1_offset=Vector3(portion.position.x,portion.position.y,0.)
  m.roughness=.69
  m.metallic=.083
  paint[key]=m
 var node=MeshInstance3D.new()
 var face=QuadMesh.new()
 face.size=size
 node.mesh=face
 node.material_override=paint[key]
 node.transform=Transform3D(basis,pt(p))
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 r.add_child(node)
 return node

func build(room):
 r=room
 rng.seed=1710
 gilt=r.worked("e8b466",.666)
 brass=r.brass
 ivory=stock("fff1dd")
 vellum=stock("e7cda4")
 cord=r.mat("916d46","quatrefoil_jacquard_fabric")
 red=r.mat("9d2818","",.021,.102)
 teal=r.mat("214745","",.026,.172)
 dark=r.dark
 jet=r.mat("282325","wood_table_001")
 bronze=r.worked("975336",.944)
 boxwood=r.mat("ba743d","wood_table_001")
 journal()
 incoming()
 deeds()
 miniature()
 harp()
 rails()

func place(x,tier,z,angle=.0):
 anchor=BACK+FRAME*Vector3(x,.267+.49*tier,z)
 basis=FRAME*Basis(Vector3.UP,angle)

func journal():
 place(.019,2,.386,.031)
 # An open-ended portable writing chest with the owner's leaf tooling.
 block(dark,Vector3(0.,.041,-.064),Vector3(.412,.082,.243))
 block(teal,Vector3(0.,.196,-.064),Vector3(.389,.256,.226))
 for s in [-1.,1.]:
  block(boxwood,Vector3(.175*s,.197,.054),Vector3(.019,.271,.029))
  for level in [.09,.302]:
   block(bronze,Vector3(.155*s,level,.075),Vector3(.06,.038,.014))
   for k in [-1.,1.]:oval(gilt,Vector3(s*.155+k*.018,level,.083),Vector3.ONE*.008)
 for y in [.012,.073,.324]:
  block(brass,Vector3(0.,y,.058),Vector3(.409,.008,.011))
 block(dark,Vector3(0.,.319,-.065),Vector3(.4,.025,.233))
 image(preload("res://boards.png"),Vector3(0.,.2,.05),Vector2(.34,.232),Rect2(.337,.016,.323,.456))
 # The fold-away carrying handle has two short chased pivots.
 for s in [-1.,1.]:
  coin(gilt,Vector3(.069*s,.333,-.038),.036,.014,Vector3.UP)
  beam(brass,Vector3(.069*s,.337,-.038),Vector3(.048*s,.361,-.041),.009)
 beam(teal,Vector3(-.05,.361,-.041),Vector3(.05,.361,-.041),.017)
 for level in [.121,.263]:
  block(dark,Vector3(0.,level,.054),Vector3(.348,.016,.008))
  block(gilt,Vector3(0.,level,.059),Vector3(.346,.003,.003))
 for x in [-.172,.172]:
  block(teal,Vector3(x,.039,.056),Vector3(.051,.059,.008))
 block(brass,Vector3(0.,.217,.064),Vector3(.035,.111,.015))
 block(gilt,Vector3(0.,.191,.066),Vector3(.046,.046,.022),Basis(Vector3.BACK,PI*.25))
 coin(teal,Vector3(0.,.19,.078),.024,.007)
 coin(gilt,Vector3(0.,.199,.083),.005,.006)
 block(jet,Vector3(0.,.184,.083),Vector3(.005,.013,.004))
 for x in [-.132,-.041,.047,.129]:
  oval(brass,Vector3(x,.042,.062),Vector3(.012,.012,.006))

func incoming():
 place(.711,2,.371,-.038)
 for s in [-1.,1.]:
  block(dark,Vector3(s*.201,.129,-.062),Vector3(.035,.258,.261))
  block(boxwood,Vector3(s*.201,.142,.067),Vector3(.02,.225,.014))
 for i in 3:
  var y=.016+i*.114
  block(dark,Vector3(0.,y,-.057),Vector3(.464,.032,.298))
  block(brass,Vector3(0.,y,.091),Vector3(.46,.005,.005))
  # Paper bundles pulled forward. Uneven ink-blackened fore edges
  # and narrow cords catch light where the planes overlap.
  var depth=.079
  for k in [6,4,3][i]:
   var angle=sin(7.4*k+i*2.12)*.038
   var side=.012*sin(8.18*k+i*3.1)
   var size=.295+sin(6.47*k+i*.563)*.042
   var ahead=depth-.016*cos(5.34*k+i*2.77)
   var level=y+.0225+k*.013
   var center=Vector3(side,level,ahead-.102)
   var rot=Basis(Vector3.UP,angle)
   block(ivory if (k+i)%3 else vellum,center,Vector3(size,.013,.204),rot)
   block(ink(k+i),center+rot*Vector3(0.,-.004,.102),Vector3(size*.983,.001,.002),rot)
   block(cord,center+rot*Vector3(size*.213,.001,.0),Vector3(.005,.015,.206),rot)
 # A half-open dispatch left standing in the top compartment.
 var seal=Vector3(-.042,.302,.046)
 block(vellum,seal,Vector3(.21,.112,.016))
 for s in [-1.,1.]:beam(cord,seal+Vector3(s*.103,.052,.009),seal+Vector3(0.,-.011,.009),.0035)
 coin(red,seal+Vector3(0.,-.011,.01),.029,.009)
 coin(bronze,seal+Vector3(0.,-.011,.016),.014,.004)

func ink(i):
 return [dark,teal,red][i%3]

func deeds():
 place(-.675,2,.373,.074)
 # A row of bound deeds on a low scalloped stand, with visible turns
 # of vellum and a buckle at both ends of the leather.
 block(boxwood,Vector3(0.,.012,-.06),Vector3(.471,.024,.272))
 for j in 5:
  var x=(j-2)*.085
  var length=.294+.071*cos(j*4.)
  var center=Vector3(x,.024+length*.5,-.014*cos(j*4.4))
  coin(vellum if j%2 else ivory,center,.083,length,Vector3.UP)
  for s in [-1.,1.]:
   var h=center+Vector3.UP*length*.5*s
   coin(cord,h-Vector3.UP*s*.01,.086,.013,Vector3.UP)
   if s>0:
    coin(dark,h,.065,.002,Vector3.UP)
    coin(vellum,h,.051,.003,Vector3.UP)
    coin(dark,h,.033,.004,Vector3.UP)
  coin(red if j==3 else teal,center,.086,.028,Vector3.UP)
  oval(gilt,center+Vector3.BACK*.043,Vector3(.016,.016,.008))
 for s in [-1.,1.]:
  block(dark,Vector3(s*.221,.079,-.059),Vector3(.022,.158,.239))
  block(gilt,Vector3(s*.221,.158,-.059),Vector3(.024,.008,.241))
 block(dark,Vector3(0.,.081,.058),Vector3(.454,.065,.013))
 for s in [-1.,1.]:
  block(bronze,Vector3(s*.18,.082,.067),Vector3(.026,.069,.008))
  coin(gilt,Vector3(s*.18,.084,.073),.018,.005)

func miniature():
 place(-.366,3,.391,-.087)
 # Two feet and a leaning back stay below the shelf above.
 block(dark,Vector3(.0,.013,-.042),Vector3(.296,.026,.205))
 block(gilt,Vector3(.0,.026,.048),Vector3(.282,.005,.011))
 beam(dark,Vector3(.0,.021,-.134),Vector3(.0,.272,-.047),.018)
 basis=basis*Basis(Vector3.RIGHT,-.102)
 var centre=Vector3(.0,.2,.016)
 block(boxwood,centre,Vector3(.248,.348,.025))
 var drawing=image(preload("res://riverbird.png"),centre+Vector3.BACK*.013,Vector2(.212,.303))
 drawing.material_override.albedo_color=Color("e0dfdd")
 drawing.material_override.roughness=.94
 for s in [-1.,1.]:
  block(gilt,centre+Vector3(s*.106,.0,.015),Vector3(.006,.308,.004))
  block(brass,centre+Vector3(s*.117,.0,.016),Vector3(.014,.349,.01))
  block(gilt,centre+Vector3(.0,s*.1515,.015),Vector3(.216,.006,.004))
  block(brass,centre+Vector3(.0,s*.164,.016),Vector3(.246,.019,.011))
  for k in [-1.,1.]:
   var p=centre+Vector3(.112*s,.159*k,.027)
   block(bronze,p,Vector3(.022,.022,.004),Basis(Vector3.BACK,.785))
   oval(gilt,p+Vector3.BACK*.004,Vector3.ONE*.011)

func harp():
 place(.406,3,.385,-.112)
 block(boxwood,Vector3(.0,.016,-.026),Vector3(.317,.032,.154))
 block(jet,Vector3(.0,.034,-.026),Vector3(.296,.014,.145))
 for s in [-1.,1.]:
  block(gilt,Vector3(.0,.014,.046*s-.026),Vector3(.308,.004,.013))
 var origin=Vector3(.123,.051,.0)
 var tail=Vector3(-.107,.064,.0)
 var bow=Vector3(.129,.355,.0)
 beam(boxwood,tail,origin,.051)
 beam(gilt,tail+Vector3(.0,.011,.018),origin+Vector3(.0,.014,.018),.007)
 beam(boxwood,origin,bow,.028)
 beam(gilt,origin+Vector3(.0,.05,.014),bow+Vector3(.0,-.035,.014),.006)
 for y in [.089,.106,.317,.333]:coin(gilt,Vector3(.126,y,.0),.039,.009,Vector3.UP)
 var angle=Vector3(-.131,.141,.0)
 beam(bronze,tail,angle,.026)
 path(boxwood,angle,Vector3(-.117,.332,.0),bow,.022,18)
 path(gilt,angle+Vector3.BACK*.01,Vector3(-.117,.332,.01),bow+Vector3.BACK*.01,.004,18)
 # A shallow, curved neck is pierced for individual pegs.
 for i in 13:
  var f=.183+.0523*i
  var p=angle.lerp(Vector3(-.117,.332,.0),f).lerp(Vector3(-.117,.332,.0).lerp(bow,f),f)
  var low=tail.lerp(origin,clampf((p.x+.107)/.23,.0,1.))
  var drop=Vector3(.0,.0,.009)
  beam(ivory if i%4 else red,low+drop,p+drop,.00265 if i<6 else .00211)
  coin(gilt,p,.009,.033)
 for p in [tail,bow,angle]:
  oval(bronze,p,Vector3.ONE*.037)
  coin(gilt,p+Vector3.BACK*.016,.019,.008)
  coin(teal,p+Vector3.BACK*.02,.012,.006)
 path(boxwood,bow,Vector3(.153,.413,.0),Vector3(.09,.376,.0),.01)
 oval(gilt,Vector3(.088,.376,.0),Vector3.ONE*.017)

func rails():
 # A locally illuminated reveal focuses the working shelves at reading distance.
 place(.0,2,.445)
 for i in [0,2,3,4,5]:
  var y=-.031+(i-2)*.49
  for x in [-.927,.961]:
   block(brass,Vector3(x,y,.012),Vector3(.187,.037,.009))
   for s in [-1.,1.]:coin(gilt,Vector3(x+.071*s,y,.019),.009,.007)
 roundlight()

func stock(col):
 var m=StandardMaterial3D.new()
 m.albedo_color=Color(col)
 m.albedo_texture=preload("res://stationery.png")
 m.uv1_offset=Vector3(.029,.018,0.)
 m.uv1_scale=Vector3(.941,.205,1.)
 m.normal_enabled=true
 m.normal_texture=preload("res://brown_leather_normal.jpg")
 m.normal_scale=.134
 m.roughness=.87
 return m

func roundlight():
 place(.0,3,.374)
 # An opal reading lamp suspended in a brass cage. The pale bead
 # near its crown is also the place to return to Home.
 var opal=ShaderMaterial.new()
 opal.shader=preload("res://opal.gdshader")
 opal.set_shader_parameter("veins",preload("res://quarry.png"))
 opal.set_shader_parameter("pitting",preload("res://brown_leather_normal.jpg"))
 var jewel=r.mat("f0b671","",.279,.291)
 var up=Vector3.UP
 for item in [[.009,.018,.217,jet],[.023,.014,.2,brass],[.035,.013,.183,gilt],
   [.051,.021,.153,bronze],[.073,.023,.172,brass],[.262,.016,.186,bronze],
   [.273,.009,.192,gilt],[.284,.015,.175,brass],[.297,.014,.143,bronze],[.316,.021,.073,brass]]:
  coin(item[3],up*item[0],item[2],item[1],up)
 oval(jet,up*.29,Vector3(.191,.054,.191))
 oval(opal,up*.171,Vector3(.157,.216,.157))
 oval(jewel,up*.337,Vector3(.032,.041,.032))
 for i in 6:
  var a=(i+.5)*PI/3.
  var n=Vector3(sin(a),0.,cos(a))
  var t=Vector3(-n.z,0.,n.x)
  var low=n*.076+up*.078
  var high=n*.078+up*.264
  beam(brass,low,high,.01)
  oval(gilt,high-.013*up,Vector3.ONE*.015)
  for s in [-1.,1.]:
   var p=low.lerp(high,.338)
   var m=up*.197+n*.085+t*.029*s
   var last=up*.231+n*.078+t*.036*s
   path(bronze,p,n*.079+up*.159+t*.028*s,m,.004,5)
   beam(bronze,m,last,.004)
   # Fold the branch back into a mortise at the upper rim.
   var stop=up*.26+n*.081+t*.022*s
   path(bronze,last,n*.077+up*.248+t*.042*s,stop,.004,6)
   oval(gilt,last,Vector3(.007,.011,.007))
   oval(teal,last+n*.002,Vector3.ONE*.0052)
   oval(gilt,stop,Vector3.ONE*.009)
 var bulb=r.light(pt(Vector3(.0,.116,.441)),"ffdcaa",1.659,.458)
 bulb.omni_attenuation=1.171
 # Leave an envelope of space for the top moulding, and for the
 # scrolls' actual rolled diameter on the lower shelf.
 place(-.364,0,.318)
 chartrolls(3)
 miscellany()

# These bits describe five ordinary Home folders, never path names or contents.
func fit(navigator):
 for i in FIGURES.size():
  var item=FIGURES[i]
  controls.append(navigator.add(BACK+FRAME*item[2],item[1]+"   ·   "+item[0]+" folder","shelf-"+str(i),item[3]))

func accepts(index,eye):
 var j=controls.find(index)
 if j<0 or !(shown & (1<<j)) or eye.y>2.52:return false
 if eye.z< -2.23 or eye.z>.063 or eye.x<1.725:return false
 return eye.distance_to(BACK+FRAME*FIGURES[j][2])<3.209

# Small repairs and collections. Positions are measured from each shelf.
func bay(side,z,x,tier,front,angle=.0):
 basis=Basis(Vector3.UP,-side*PI*.5)
 anchor=Vector3(side*5.3,.267+tier*.49,z)+basis*Vector3(x,.0,front)
 basis=basis*Basis(Vector3.UP,angle)

func bound_case(size,tone):
 block(tone,Vector3(.0,size.y*.5,.0),size)
 var level=size.y*.71
 block(dark,Vector3(.0,level,.0),Vector3(size.x+.004,.006,size.z+.004))
 for s in [-1.,1.]:
  var x=s*(size.x*.5-.042)
  block(bronze,Vector3(x,size.y*.5,.0),Vector3(.023,size.y+.004,size.z+.009))
  for y in [.017,level-.021,size.y-.017]:coin(gilt,Vector3(x,y,size.z*.5+.005),.008,.007)
  beam(brass,Vector3(s*.052,size.y,.0),Vector3(.048*s,size.y+.027,.0),.01)
 beam(dark,Vector3(-.05,size.y+.027,.0),Vector3(.05,size.y+.027,.0),.017)
 var hasp=Vector3(.0,level-.008,size.z*.5+.007)
 block(brass,hasp,Vector3(.034,.068,.01))
 coin(gilt,hasp+Vector3.BACK*.01,.027,.015)
 coin(jet,hasp+Vector3.BACK*.017,.011,.006)

func spool(p,h,w,tone):
 var up=Vector3.UP
 coin(tone,p+up*h*.47,w-.011,h*.84,up)
 for dy in [.023,.926]:
  coin(boxwood,p+up*dy*h,w,.082*h,up)
  coin(bronze,p+up*(dy+.038)*h,w-.005,.006,up)
 coin(jet,p+up*h*.98,w*.281,.003,up)
 for j in 5:
  var turn=PI*(.043*j-.06)
  var dir=up.rotated(Vector3.BACK,turn)
  coin(tone,p+up*(.14+.151*j)*h,w-.007,.008,dir)

func chartrolls(rows):
 var phase=r.papers.phase
 var direction=atan2(-basis.x.z,basis.x.x)
 for i in rows:
  for j in range(rows-i):
   var spot=Vector3(.0,.041+i*.071,.082*(j-(rows-i-1)*.5))
   r.papers.scroll(pt(spot),direction+.009*sin(j*5.+i*1.1))
 r.papers.phase=phase

func jar(at,height,glaze,leaves=0):
 # A turned vessel with a hollow neck, a gilded lip and an irregular foot.
 var wall=SurfaceTool.new()
 wall.begin(Mesh.PRIMITIVE_TRIANGLES)
 var contour=[[.158,.0],[.178,.021],[.157,.069],[.204,.12],[.272,.236],[.31,.454],
  [.285,.574],[.238,.667],[.116,.742],[.089,.801],[.098,.91],[.137,.954],[.136,1.],
  [.1,1.],[.079,.923],[.073,.854],[.0,.842]]
 for j in 19:
  for i in range(1,contour.size()):
   var a=Vector2(contour[i-1][0],contour[i-1][1])
   var b=Vector2(contour[i][0],contour[i][1])
   var step=(b-a).normalized()
   for k in [0,1,2,0,2,3]:
    var t=(j+int(k==1 or k==2))/19.
    var theta=TAU*t
    var w=a if k<2 else b
    var bearing=Vector3(cos(theta),0.,sin(theta))
    var normal=(step.y*bearing-step.x*Vector3.UP).normalized()
    wall.set_normal(normal)
    wall.set_uv(Vector2(t,w.y))
    wall.add_vertex(height*(bearing*w.x*(1.+.019*sin(theta*5.))+Vector3.UP*w.y))
 wall.index()
 var n=MeshInstance3D.new()
 n.mesh=wall.commit()
 n.material_override=glaze
 n.transform=Transform3D(basis,pt(at))
 r.add_child(n)
 for band in [[.965,.282],[.771,.223],[.234,.552],[.023,.362]]:
  coin(brass,at+Vector3.UP*height*band[0],height*band[1],height*.018,Vector3.UP)
 if leaves:
  var mouth=at+Vector3.UP*height
  for i in leaves:
   var tip=Vector3(-.125+.254*float(i)/leaves,.069+.078*sin(1.93*i),.075*cos(i*1.17))
   var joint=mouth+tip*.43
   var end=mouth+tip
   beam(boxwood,mouth-Vector3.UP*.009,joint,.003)
   beam(boxwood,joint,end,.002)
   for k in 4:
    var axis=Vector3(.074*sin(k*2.294+i),.052*cos(i*.541+k),.034)
    r.botany.leaf(pt(joint.lerp(end,k/4.)),basis*axis,basis*Vector3.UP,.081,9+(k+i)%12,.039,.87)

func miscellany():
 # To the right of the fire a traveller's chart rolls and mending tools
 # lie near the pack. Across it someone was pressing leaves between stones.
 bay(-1.,3.82,-.445,2,.266)
 chartrolls(3)
 bay(-1.,3.82,.406,1,.286,.013)
 bound_case(Vector3(.433,.128,.262),dark)
 spool(Vector3(-.155,.128,-.018),.138,.119,teal)
 spool(Vector3(-.043,.128,.008),.112,.084,red)
 spool(Vector3(.141,.128,.012),.156,.104,cord)
 bay(-1.,3.82,.735,4,.259)
 jar(Vector3.ZERO,.301,teal)
 bay(-1.,-3.95,.65,3,.259)
 jar(Vector3(-.034,0.,.0),.196,teal,6)
 jar(Vector3(.13,0.,.053),.133,bronze)
 bay(-1.,-3.95,-.436,1,.251)
 var rock=r.mat("a09a8a","mossy_rock")
 for i in 4:
  block(vellum if i%2 else rock,Vector3(.0,i*.042+.021,.0),Vector3(.442,.042,.261),Basis(Vector3.UP,.046*sin(i*2.)))
  for j in 3:
   var x=rng.randf_range(-.154,.151)
   var start=Vector3(x,.04*(i+1),.099)
   r.botany.leaf(pt(start),basis*Vector3(.031,-.009,.167),Vector3.UP,.164,10+i+j,.012,.94)
 bay(-1.,-3.95,-.712,6,.265)
 bound_case(Vector3(.313,.251,.284),jet)
 bay(1.,-3.95,.098,0,.266,-.045)
 chartrolls(3)
 bay(1.,-3.95,-.668,3,.261)
 jar(Vector3(.062,.0,-.04),.304,bronze)
 jar(Vector3(-.087,.0,.064),.148,jet)
 bay(1.,-3.95,.509,5,.266)
 bound_case(Vector3(.424,.203,.249),boxwood)
 bay(1.,-1.36,-.602,5,.268)
 chartrolls(3)
