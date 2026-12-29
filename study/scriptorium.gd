extends RefCounted
## The surveyor's book. The drawing was made from this side of the falls.
## Bindings, cut edges, nibs and wax all have different silhouettes at eye level.
const SPINE=Vector3(.004,1.063,-.357)
var r
var paper
var deckle
var gold
var bronze
var feather
var ink
var ribbon
var styles={}
var rng=RandomNumberGenerator.new()

func style(col,metal=0.,rough=.87,image=null):
 var m=StandardMaterial3D.new()
 m.albedo_color=Color(col)
 m.roughness=rough
 m.metallic=metal
 m.cull_mode=BaseMaterial3D.CULL_DISABLED
 m.vertex_color_use_as_albedo=true
 m.vertex_color_is_srgb=true
 if image:
  m.albedo_texture=image
  m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 var g=SurfaceTool.new()
 g.begin(Mesh.PRIMITIVE_TRIANGLES)
 styles[g]=m
 return g

func stitch(g,p,t=Color.WHITE,uv=Vector2.ZERO):
 g.set_color(t)
 g.set_uv(uv)
 g.add_vertex(p)

func sheet(g,points,tones):
 for j in [0,1,2,0,2,3]:
  stitch(g,points[j],tones[j])

func mount(room):
 r=room
 rng.seed=78082
 paper=style("ffffff")
 var volume=ShaderMaterial.new()
 volume.shader=preload("res://herbal.gdshader")
 volume.set_shader_parameter("folios",preload("res://vellum.png"))
 volume.set_shader_parameter("tooth",preload("res://brown_leather_normal.jpg"))
 preload("res://irradiance.gd").resting(volume,"writing")
 styles[paper]=volume
 r.air.joinery.append(volume)
 deckle=style("fff0c9")
 gold=style("ffd998",.67,.35)
 bronze=style("cb925b",.7,.44)
 styles[gold]=r.worked("facb88",.29,true)
 styles[bronze]=r.worked("c79055",1.,true)
 ink=style("39302c",.48,.24)
 feather=style("f0dda8",0.,.72)
 ribbon=style("ffffff")
 styles[ribbon]=ShaderMaterial.new()
 styles[ribbon].shader=preload("res://silk.gdshader")
 binding()
 writing()
 dial()
 for g in styles:
  g.index()
  g.generate_normals()
  var o=MeshInstance3D.new()
  o.mesh=g.commit()
  o.material_override=styles[g]
  r.add_child(o)

# v runs down a page, u runs away from the gutter.
func surface(u,v,s,depth=1.,curl=true):
 var x=(.002+u*.412+.00105*sin(v*17.+u*.7)*u)*s
 var lift=pow(u,3.)*pow(v if s>0 else 1.-v,6.)
 var fall=.0017*sin(13.*v+6.*u)*u+.0012*cos(23.*u+5.*v)*v
 var y=.022+depth*(.037+.036*(1.-pow(1.-u,9.))-.021*u+fall)
 var z=.536*(v-.5)+.0013*sin(17.*u+v)+.002*s*u
 if curl:
  y+=lift*(.048 if s>0 else .022)+.002
  x-=s*lift*.011
  z+=lift*(-.014 if s>0 else .008)
 return SPINE+Vector3(x,y,z)

func vellum(which,shape,cols,rows):
 var uv0=Vector2(.004+float(which%2)*.5,.004+floor(which/2.)*.5)
 var grid=[]
 for i in rows+1:
  var row=[]
  for j in cols+1:
   var u=j/float(cols)
   var v=i/float(rows)
   var vertex=shape.call(u,v)
   row.append([vertex[0],Color.WHITE*vertex[1],uv0+Vector2(u,v)*.492])
  grid.append(row)
 for i in rows:
  for j in cols:
   var rect=[grid[i][j],grid[i][j+1],grid[i+1][j+1],grid[i+1][j]]
   for k in [0,1,2,0,2,3]:
    var vertex=rect[k]
    stitch(paper,vertex[0],vertex[1],vertex[2])

func binding():
 var leather=r.mat("713c2b","brown_leather")
 # Wooden boards. A double-gilt line breaks at each of the corner guards.
 for s in [-1,1]:
  r.put(leather,SPINE+Vector3(.222*s,.011,0),Vector3(.441,.021,.576))
  for z in [-.274,.274]:
   r.put(r.gold,SPINE+Vector3(.218*s,.021,z),Vector3(.398,.002,.0025))
   r.put(r.brass,SPINE+Vector3(.414*s,.013,z),Vector3(.068,.023,.041))
   r.put(r.gold,SPINE+Vector3(.418*s,.025,z),Vector3(.01,.009,.01),"orb")
   # Fine lines of darker sewing thread between the paper sections.
   for k in 5:
    var start=surface(.015,.5+sign(z)*.498,s,k/5.,false)
    chain(bronze,start,start+Vector3(.018*s,.011,.001),.0022,.0016,6)
  for k in 2:
   var edge=SPINE+Vector3(.429*s,.011,(k-.5)*.31)
   r.put(r.brass,edge,Vector3(.037,.023,.049))
   r.put(r.gold,edge+Vector3(s*.021,.005,.0),Vector3(.018,.012,.027),"orb")
  # Each section has a slightly different cut and an occluded lip.
  for k in 13:
   var thickness=1./13.
   var ext=rng.randf_range(-.0016,.0012)
   var tint=Color("efd19a")*rng.randf_range(.71,1.0)
   for edge in 3:
    var n=18
    var first=[]
    for j in n+1:
     var u=j/float(n)
     var band=[]
     for h in [0.,.81,1.]:
      var cut=ext+h*.0007+.00035*sin(k*17.+u*51.)
      var d=(k+h)*thickness
      if edge==2:
       band.append(surface(1.,u,s,d,false)+Vector3(cut*s,0,0))
      else:
       band.append(surface(u,float(edge),s,d,false)+Vector3(0,0,cut*(2*edge-1)))
     if j>0:
      sheet(deckle,[first[0],first[1],band[1],band[0]],[tint*.71,tint,tint,tint*.71])
      sheet(deckle,[first[1],first[2],band[2],band[1]],[tint*.81,tint*.42,tint*.42,tint*.81])
     first=band
  for i in 22:
   for j in 8:
    var points=[]
    for e in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
     points.append(surface((i+e.x)/22.,(j+e.y)/8.,s,1.,false))
    var under=Color("c5a46e")*smoothstep(-.24,.31,i/22.)
    sheet(deckle,points,[under,under,under,under])
  vellum(1 if s<0 else 3,func(x,y):
   var u=x if s>0 else 1.-x
   var p=surface(u,y,s)
   var shade=(.63+.37*smoothstep(0.,.12,u))*(.97+.03*cos(y*9.+u*18.))
   return [p,shade]
   ,34,21)
 # Two pages may be kept open. The cloth leaves the gutter inside
 # the gathering, turns over the fore-edge and spills onto the desk.
 for i in 2:keeper(i)

const STUDS=[Vector3(-.156,.953,.148),Vector3(.156,.933,.148)]

func keeper(i):
 var left=i==0
 var sign_x=-1. if left else 1.
 var stop=STUDS[i]
 var path=PackedVector3Array([
  Vector3(.011,1.102,-.217),Vector3(.067,1.129,-.118),Vector3(.073,1.133,-.094),
  Vector3(.079,1.132,-.081),Vector3(.087,1.114,-.072),Vector3(.092,1.082,-.066),
  Vector3(.097,1.075,-.061),Vector3(.106,1.072,-.05),Vector3(.122,1.068,-.036),
  Vector3(.141,1.065,.014),Vector3(.15,1.059,.085),Vector3(.152,1.05,.111),
  Vector3(.154,1.045,.119),Vector3(.155,1.034,.133),Vector3(.156,1.015,.141),
  Vector3(.156,.985,.145),Vector3(.156,stop.y,.148),Vector3(.156,stop.y-.023,.149),
  Vector3(.154,stop.y-.052,.151)])
 var previous=[]
 var metres=.0
 var colour=Color("9c1510" if left else "dc8419")
 for k in path.size():
  var row=[]
  if k:metres+=path[k].distance_to(path[k-1])
  var falling=smoothstep(11.,16.,k)
  for a in 11:
   var u=a/10.
   var x=2.*u-1.
   var p=path[k]
   p.x=p.x*sign_x+x*.022
   var ridge=(.00064+.00084*falling)*sin(6.*x+.52*k)
   p.y+=ridge*(1.-falling)
   p.z+=(ridge+.0025*x*sin(k*.91+i))*falling
   if k==path.size()-1:p.y+=.023*(1.-absf(x))
   row.append([p,colour*(.88+.12*cos(3.7*x+.122*k)),Vector2(u,metres)])
  if k>0:
   for a in 10:
    for v in [previous[a],previous[a+1],row[a+1],previous[a],row[a+1],row[a]]:
     stitch(ribbon,v[0],v[1],v[2])
  previous=row
 # Gold lip, recessed enamel and an eight-pointed rosette.
 var next=Vector3.BACK
 chain(bronze,stop-next*.004,stop+next*.003,.0186,.0182,22)
 chain(gold,stop+next*.003,stop+next*.006,.0183,.0166,32)
 chain(gold,stop+next*.006,stop+next*.0062,.0166,.014,32)
 chain(ink,stop+next*.006,stop+next*.0064,.0141,.0141,24)
 chain(ink,stop+next*.0064,stop+next*.0067,.0141,.00008,24)
 for k in 8:
  var ang=k*TAU/8.
  var a=Vector3(cos(ang),sin(ang),0.)
  var v=Vector3(-a.y,a.x,0.)
  var bead=stop+next*.0062+(.0154*a)
  chain(gold,bead,bead+next*.00141,.00124,.00038,7)
  var hub=stop+next*.0072
  var spike=.0127 if k%2==0 else .009
  for s in [-1.,1.]:
   for p in [hub+next*.0023,hub+v*.003*s+a*.003,hub+a*spike]:stitch(gold,p)
 chain(gold,stop+next*.0084,stop+next*.0102,.00371,.0028,16)
 chain(bronze,stop+next*.0102,stop+next*.01035,.00291,.00005,16)
 var gem=style("369478" if left else "ab2412",.15,.21)
 chain(gem,stop+next*.01035,stop+next*.01137,.00241,.00192,10)
 chain(gem,stop+next*.01137,stop+next*.01189,.00192,.00002,10)

func chain(g,a,b,ra,rb,n,t=Color.WHITE):
 var axis=(b-a).normalized()
 var u=axis.cross(Vector3.UP if abs(axis.y)<.8 else Vector3.RIGHT).normalized()
 var v=axis.cross(u)
 for j in n:
  var phi=j*TAU/n
  var hand=u*cos(phi)+v*sin(phi)
  var next=u*cos(phi+TAU/n)+v*sin(phi+TAU/n)
  sheet(g,[a+hand*ra,b+hand*rb,b+next*rb,a+next*ra],[t,t,t,t])

func spun(g,p,contour,n=36):
 for i in range(1,contour.size()):
  var a=contour[i-1]
  var b=contour[i]
  chain(g,p+Vector3.UP*a[0],p+Vector3.UP*b[0],a[1],b[1],n,Color.WHITE*(b[2] if b.size()>2 else 1.))

func writing():
 var well=Vector3(-.559,1.06,-.459)
 spun(ink,well,[[0.,.046],[.01,.063],[.021,.065],[.033,.059],[.066,.073],[.088,.062],[.11,.031],[.125,.031],[.129,.024],[.103,.021],[.1,0.]])
 spun(bronze,well,[[.0,.056],[.006,.07],[.014,.071],[.018,.062],[.028,.062],[.033,.054]])
 spun(gold,well,[[.076,.068],[.088,.064],[.096,.057],[.102,.036],[.117,.037],[.119,.045],[.13,.044],[.132,.026],[.117,.024]])
 for j in 14:
  var a=j*TAU/14.
  var v=Vector3(cos(a),0,sin(a))
  chain(bronze,well+v*.057+Vector3.UP*.022,well+v*.074+Vector3.UP*.073,.002,.0036,5)
  var petal=well+v*.074+Vector3.UP*.071
  chain(gold,petal,petal-v*.012+Vector3.UP*.018,.0041,.001,6)
 var tip=well+Vector3.UP*.105
 # Separate down at the calamus, a long leading edge and a few torn
 # notches. A second bend breaks up the straight comb of the early vane.
 var quill=func(u):
  return tip+Vector3(-.103*u-.165*u*u,.595*u-.112*u*u,-.065*u-.086*u*u+.094*u*u*u)
 for i in 29:
  var v=i/29.
  chain(feather if i>3 else ink,quill.call(v),quill.call((i+1.)/29.),.0043-.0039*v,.00417-.0039*v,7)
 for s in [-1,1]:
  for j in 28:
   var v=.217+j*.0039
   var from=quill.call(v)
   var axis=Vector3(.64*s,.45+rng.randf()*.6,rng.randf_range(-.618,.642)).normalized()
   var peak=from+axis*rng.randf_range(.014,.041)
   var tint=Color("ded0ba")*rng.randf_range(.73,1.)
   chain(feather,from,peak,.00087,.00039,4,tint)
   chain(feather,peak,peak+Vector3(.022*s,.031,.0)*rng.randf_range(.307,.668),.00039,.0001,4,tint)
  var count=174
  for i in count:
   var v=i/float(count)
   var u=.284+.715*v
   var opening=0.
   for tear in ([.179,.388,.697,.837] if s>0 else [.094,.277,.301,.571,.776,.88]):
    opening+=exp(-pow((v-tear)*84.,2.))
   if opening>.969:continue
   var width=(.053 if s<0 else .042)*pow(sin(PI*pow(v,.77)),.741)*rng.randf_range(.953,1.015)
   width*=1.-.519*opening
   if i==0:continue
   var shear=width*(1.16+.87*v)
   var bands=.47+.44*sin(v*32.+.62*s+.4*sin(v*13.))
   var color=Color("fdefd9").lerp(Color("674838"),.11+.515*pow(v,3.)+.61*pow(bands,3.))*rng.randf_range(.797,1.)
   var p=quill.call(u)
   var q=quill.call(u+.00431)
   var axis=Vector3(.83*s,.474*s,.21*s).normalized()
   var shade=color*.63
   for j in range(1,4):
    var f=j/3.
    var t=u+shear*f
    var curve=.49*width*sin(f*PI*.82)
    var bend=axis*width*f+Vector3(0.,width*.19*f*f,-curve-.35*width*f)
    var end=quill.call(minf(1.,t))+bend
    var end2=quill.call(minf(1.,t+.0042))+bend
    var dye=color.lerp(Color("b19c7e"),pow(f,8.)*.27)
    sheet(feather,[p,end,end2,q],[shade,dye,dye,shade])
    shade=dye
    p=end
    q=end2
 # Unsent draft at the back, tide chart peeking out beneath the notes.
 vellum(2,func(u,v):
  var p=Vector3(.315*(u-.5),.001+.014*pow(v,4.)*pow(u,4.),.429*(v-.5)).rotated(Vector3.UP,-.19)
  return [Vector3(.124,1.062,-.897)+p,.85+.12*u]
  ,12,12)
 vellum(0,func(u,v):
  var p=Vector3(.33*(u-.5),.002+.021*pow(1.-u,4.)*pow(v,2.),.407*(v-.5)).rotated(Vector3.UP,.22)
  return [Vector3(.197,1.065,-.893)+p,.91+.07*v]
  ,13,12)
 stamp()
 # Four papers, three dead leaves and the fresh blue specimen on the
 # open book. A corner of the back sheet is visible above the gutter.
 for dry_leaf in [Vector3(.02,1.069,-.809),Vector3(.064,1.07,-.854),Vector3(.313,1.071,-.763)]:
  r.botany.leaf(dry_leaf,Vector3(cos(dry_leaf.z*14.),0.,sin(dry_leaf.z*14.)),Vector3.UP,.048,rng.randi_range(3,8),0.,.844)

func stamp():
 # Wax squeezed out past the edge of a cold signet. Only this surface
 # responds to unread counts. The gilt engraving rests on the central bed.
 var centre=Vector3(-.628,1.073,-.156)
 var press=SurfaceTool.new()
 press.begin(Mesh.PRIMITIVE_TRIANGLES)
 var shape=[[.0001,.0],[.0275,.0],[.035,.0012],[.0354,.0031],[.0319,.0053],[.029,.0094],[.0275,.0122],[.024,.0119],[.0221,.0091],[.0001,.0091]]
 var last=[]
 for i in 55:
  var a=i/54.*TAU
  var row=[]
  var axis=Vector3(cos(a),0,sin(a))
  var squeeze=.0037*cos(a*5.+.72)+.0026*sin(a*8.)+.0014*cos(a*17.+.29)
  for j in shape.size():
   var bulge=squeeze*[0.,.38,1.,1.,.81,.29,.11,.04,.0,.0][j]
   var height=shape[j][1]+.37*bulge
   var p=centre+Vector3.UP*height+axis*(shape[j][0]+bulge)
   row.append(p)
   if !j or !i:continue
   for point in [last[j-1],last[j],row[j],last[j-1],row[j],row[j-1]]:
    press.add_vertex(point)
  last=row
 press.index()
 press.generate_normals()
 var wax=r.mat("87261b","",.091)
 wax.cull_mode=BaseMaterial3D.CULL_DISABLED
 wax.roughness=.41
 var body=MeshInstance3D.new()
 body.mesh=press.commit()
 body.material_override=wax
 r.add_child(body)
 r.letter=body
 var face=centre+Vector3.UP*.0091
 var last_bead=face+Vector3.RIGHT*.0194
 for j in range(1,42):
  var a=TAU*j/41.
  var next=face+Vector3(cos(a),0,sin(a))*.0194
  chain(bronze,last_bead,next,.0006,.00064,5)
  last_bead=next
 for i in 8:
  var a=i*TAU/8.+.173
  var v=Vector3(cos(a),0,sin(a))
  var apex=face+v*(.018 if i%2==0 else .013)
  chain(gold,face+v*.0013,apex,.0026,.00051,5)

func dial():
 # Worn meridian cage, gnomon, pierced equator and the smaller lunar orbit.
 var fixed=Vector3(.989,1.05,-.562)
 var sun=fixed+Vector3.UP*.5
 spun(ink,fixed,[[.0,.198],[.011,.242],[.043,.243],[.047,.232],[.055,.224],[.067,.17],[.076,.161],[.097,.146],[.102,.102],[.118,.072],[.128,.074],[.142,.055],[.176,.043],[.184,.052],[.196,.055],[.197,.021]],48)
 spun(bronze,fixed,[[.012,.245],[.021,.248],[.033,.248],[.037,.244],[.047,.244],[.052,.234],[.053,.202],[.078,.164],[.089,.164],[.092,.148],[.096,.133],[.111,.124],[.121,.074],[.132,.068],[.146,.061],[.15,.047]],48)
 spun(gold,fixed,[[.131,.071],[.14,.078],[.155,.075],[.17,.046],[.174,.045],[.183,.053],[.198,.044],[.205,.03]])
 for j in 52:
  var a=j*TAU/52.
  var d=Vector3(cos(a),0,sin(a))
  chain(gold,fixed+Vector3.UP*.069+d*.18,fixed+Vector3.UP*.093+d*.151,.004,.002,5)
 for s in [-1,1]:
  var joint=sun+Vector3(.306*s,0,0)
  var last=fixed+Vector3(.043*s,.109,0)
  for j in 13:
   var a=j/12.*PI*.5
   var p=Vector3(s*(.053+.266*sin(a)),.5-.372*cos(a),0)
   chain(bronze,last,fixed+p,.016-.006*j/12.,.016-.006*j/12.,10)
   last=fixed+p
  chain(gold,last,joint,.018,.009,10)
  r.put(r.gold,last,Vector3.ONE*.039,"orb")
 var globe=r.put(r.gold,sun,Vector3.ONE*.108,"orb")
 globe.mesh=globe.mesh.duplicate()
 globe.mesh.radial_segments=40
 globe.mesh.rings=20
 var k=0
 for spec in [[.302,PI*.5,.0,.0,.014],[.264,.41,.0,.04,.021],[.253,1.71,.04,.62,.009],[.219,2.322,.31,-.84,.012],[.176,.36,.24,.52,.007]]:
  var radius=spec[0]
  var basis=Basis.from_euler(Vector3(spec[1],spec[2],spec[3]))
  var axis=basis.y.normalized()
  var w=axis*spec[4]
  var count=104 if k<3 else 68
  for j in count:
   var a=TAU*j/count
   var dir=basis*Vector3(cos(a),0,sin(a))
   var step=basis*Vector3(cos(a+TAU/count),0,sin(a+TAU/count))
   var p=sun+dir*radius
   var next=sun+step*radius
   var tint=Color("ebceaa")*rng.randf_range(.84,.98)
   sheet(bronze,[p+w,p-w,next-w,next+w],[tint,tint,tint,tint])
   for s in [-1.,1.]:
    chain(gold if k<=1 else bronze,p+w*s,next+w*s,.0038,.0038,5)
   if k<2:
    var mark=.92 if (j%4==0) else -.16
    chain(gold,p-w*.85+dir*.001,p+w*mark+dir*.001,.0018,.0018,4)
   if j%26==0 and k<3:r.put(r.brass,p,Vector3.ONE*.025,"orb")
  if k==1:
   chain(bronze,sun-axis*.301,sun+axis*.296,.008,.008,12)
   for s in [-1.,1.]:r.put(r.gold,sun+axis*.274*s,Vector3.ONE*.032,"orb")
  if k==3:
   var bead=sun+basis*Vector3(-radius,0,0)
   r.put(r.mat("497776","medieval_blocks_03",.019,.39),bead,Vector3.ONE*.058,"orb")
  k+=1
