extends RefCounted
## North wall and three open bays. Units are metres. One spring line
## carries all the way out from the valley to the inner faces of the piers.
const Z=-5.33
const HALF=1.31
const SPRING=2.897
const POINT=5.481
const W=1.113
const HEIGHT=5.937
const MASONRY=7
const STONE=0
const LEAVES=1
const SWANS=2
const PALM=3
const KNOT=4
const WOOD=5
const GILT=6
const DEPTH=Vector3.BACK
const UP=Vector3.UP
var r
var material
var rng=RandomNumberGenerator.new()
var points=PackedVector3Array()
var normals=PackedVector3Array()
var stamps=PackedVector2Array()
var texture=PackedVector2Array()
var colour=PackedColorArray()
var indices=PackedInt32Array()

func vertex(p,n,uv,weather,kind,tone):
 points.append(p)
 normals.append(n)
 stamps.append(uv)
 texture.append(weather)
 colour.append(Color(clampf(tone,.0,1.),kind*.1,.0))

func tri(a,b,c):
 var face=(points[b]-points[a]).cross(points[c]-points[a])
 if face.length_squared()<1.e-17:return
 indices.append(a)
 if face.dot(normals[a]+normals[b]+normals[c])>0.:
  indices.append(c)
  indices.append(b)
 else:
  indices.append(b)
  indices.append(c)

func join(stride,i):
 if i<1:return
 var a=points.size()-1
 tri(a-stride-1,a-stride,a)
 tri(a,a-1,a-stride-1)

func flat(a,b,c,d,n,tone):
 var base=points.size()
 for p in [a,b,c,d]:
  vertex(p,n,Vector2(.5,.5),Vector2(.84*p.x,.92*p.y+.235*p.z),MASONRY,tone)
 tri(base,base+1,base+2)
 tri(base+2,base+3,base)

func close():
 var mesh=ArrayMesh.new()
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=points
 arrays[Mesh.ARRAY_NORMAL]=normals
 arrays[Mesh.ARRAY_TEX_UV]=stamps
 arrays[Mesh.ARRAY_TEX_UV2]=texture
 arrays[Mesh.ARRAY_COLOR]=colour
 arrays[Mesh.ARRAY_INDEX]=indices
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 var n=MeshInstance3D.new()
 n.mesh=mesh
 n.material_override=material
 r.add_child(n)
 points.clear()
 normals.clear()
 stamps.clear()
 texture.clear()
 colour.clear()
 indices.clear()

# The shared corner of two bays is the centre of a pier. The haunch
# offsets vanish in x at the ridge so the raised courses meet in a mitre.
func opening(x,side,a,off=.0):
 var t=1.-a
 var run=W*t*t*t+3.*1.116*t*t*a+3.*.824*t*a*a
 var y=SPRING*t*t*t+3.*4.055*t*t*a+3.*4.968*t*a*a+POINT*a*a*a
 return Vector3(x+side*run*(1.+off/W),y+1.213*off*sin(PI*.5*a),Z)

func backing(x,side):
 var last
 var outer
 for i in 49:
  var a=i/48.
  var inner=opening(x,side,a,.135)
  var edge=Vector3(x+side*(HALF+(.024 if absf(x+side*HALF)>3.8 else .0)),inner.y,Z)
  if i>0:
   for s in [-1.,1.]:
    var dz=DEPTH*(s*.178)
    flat(last+dz,inner+dz,edge+dz,outer+dz,s*DEPTH,.79)
   var normal=(inner-last).cross(DEPTH).normalized()*(-side)
   flat(last-DEPTH*.179,last+DEPTH*.179,inner+DEPTH*.179,inner-DEPTH*.179,normal,.513)
  last=inner
  outer=edge
 var top=Vector3(x,HEIGHT,Z)
 for s in [-1.,1.]:
  var dz=DEPTH*s*.178
  flat(last+dz,top+dz,Vector3(outer.x,HEIGHT,Z)+dz,outer+dz,s*DEPTH,.79)
 flat(outer+DEPTH*.178,outer-DEPTH*.178,last-DEPTH*.178,last+DEPTH*.178,-UP,.41)

# Masons' templates from the soffit to the outermost quirk. Third entry
# is the finish on the following strip, fourth is the recessed shading.
const SECTION=[
 [.0,.0,STONE,.63],[.0,.141,STONE,.73],[.004,.157,STONE,.87],
 [.012,.166,STONE,.94],[.018,.191,STONE,.78],[.012,.218,STONE,.94],
 [.021,.235,STONE,.98],[.032,.244,STONE,.97],[.047,.24,STONE,.81],
 [.054,.231,GILT,.77],[.058,.216,STONE,.53],[.064,.215,LEAVES,.89],
 [.145,.215,STONE,.49],[.151,.231,STONE,.88],[.157,.253,STONE,.94],
 [.174,.259,STONE,.81],[.192,.238,STONE,.67],[.197,.205,STONE,.49],
 [.196,.151,STONE,.58]]
const CUTS=[0.,.089,.189,.287,.389,.49,.592,.693,.796,.899,.985,1.]

func stone(x,side,a,b,shade,seed_u):
 # Each bed joint closes down into a dark core. The first and last
 # courses have broader drip edges.
 var width=b-a
 var ts=[.0,.028,.246,.5,.753,.972,1.]
 var bevel=.0061 if width>.03 else .0021
 for s in [-1.,1.]:
  for i in ts.size():
   var t=ts[i]
   var p=lerpf(a,b,t)
   var seam=-1. if i==0 and a>0. else (1. if i==ts.size()-1 and b<1. else .0)
   var cone=bevel*absf(seam)
   var tangent=opening(x,side,p-.0002).direction_to(opening(x,side,p+.0002))
   var out=tangent.cross(DEPTH)*side
   var length=opening(x,side,a).distance_to(opening(x,side,p))
   var ledge=sin(p*13.+x)*.00079
   for j in SECTION.size()-1:
    var f=SECTION[j]
    var g=SECTION[j+1]
    var n=(out*(f[1]-g[1])+DEPTH*s*(g[0]-f[0])).normalized()
    var normal=(n+tangent*.696*seam).normalized()
    for k in 2:
     var edge=SECTION[j+k]
     var off=edge[0]+cone*(1.-edge[0]*10.)
     var position=opening(x,side,p,off)
     var depth=edge[1]
     if depth>.0:depth+=ledge-cone
     position+=DEPTH*s*depth
     var uv=Vector2(t if side*s<0 else 1.-t,1.-k)
     var grain=Vector2(seed_u+length*.816,off*3.6+depth*1.39)
     var level=shade*f[3]*(1.-.426*absf(seam))
     vertex(position,normal,uv,grain,f[2],level)
    if i>0:join((SECTION.size()-1)*2,1)

func arch(x):
 for side in [-1.,1.]:
  backing(x,side)
  for i in CUTS.size()-1:
   var shade=rng.randf_range(.768,.993)
   stone(x,side,CUTS[i],CUTS[i+1],shade,rng.randf())

# Courses are turned on an elliptical centre, with an octagonal foot.
# A relief runs continuously around a bell. The columns have a slight
# belly and taper into the neck rather than continuing up as cylinders.
const FOOT=[
 [.001,.237,STONE,.39],[.064,.234,STONE,.69],[.078,.219,STONE,.79],
 [.092,.216,STONE,.91],[.099,.21,STONE,.61],[.105,.202,STONE,.52],
 [.113,.202,STONE,.754],[.127,.212,STONE,.89],[.139,.213,KNOT,.86],
 [.246,.213,STONE,.76],[.25,.224,STONE,.82],[.27,.225,STONE,.91],
 [.28,.211,STONE,.83],[.294,.177,STONE,.64],[.301,.177,STONE,.88],
 [.314,.194,STONE,.96],[.335,.201,STONE,.79],[.347,.192,STONE,.63],
 [.351,.173,STONE,.56],[.363,.167,GILT,.81],[.375,.174,STONE,.74],
 [.388,.169,STONE,.82],[.401,.145,STONE,.8]]
const BELL=[
 [2.448,.141,STONE,.75],[2.468,.173,STONE,.69],[2.475,.184,STONE,.73],
 [2.488,.185,GILT,.94],[2.497,.173,STONE,.76],[2.51,.166,SWANS,.827],
 [2.632,.169,STONE,.79],[2.636,.182,STONE,.94],[2.649,.185,STONE,.78],
 [2.655,.181,GILT,.74],[2.663,.166,STONE,.82],[2.675,.17,PALM,.83],
 [2.814,.236,STONE,.83],[2.83,.24,STONE,.69],[2.844,.236,STONE,.59],
 [2.858,.226,STONE,.67],[2.869,.241,STONE,.86],[2.878,.252,STONE,.93],
 [2.914,.252,STONE,.92],[2.928,.229,STONE,.77],[2.93,.17,STONE,.6],
 [2.931,.001,STONE,.44]]

func turning(x,z,section,sides,zscale,cut=0.,dye=1.):
 var offset=rng.randf_range(.0,1.)
 var half_count=sides>>1
 for arc in 2:
  for i in half_count+1:
   var local=i/float(half_count)
   var t=(arc+local)*.5
   var angle=t*TAU
   var step=Vector3(cos(angle),0,sin(angle))
   var oct=1./cos(fposmod(angle+PI*.125,PI*.25)-PI*.125)
   var rad=lerpf(1.,oct,cut)
   var front=Vector3(step.x,.0,step.z/zscale).normalized()
   var center=Vector3(x,.0,z)
   for j in section.size()-1:
    var f=section[j]
    var g=section[j+1]
    var normal=(front*(g[0]-f[0])+UP*(f[1]-g[1])).normalized()
    var u=local if f[2] in [PALM,KNOT] else t
    for k in 2:
     var row=section[j+k]
     var foot=center+step*Vector3(1.,1.,zscale)*rad*row[1]+UP*row[0]
     var shade=dye*f[3]*(1.-.032*cos(5.*angle+offset*TAU))
     vertex(foot,normal,Vector2(u,1.-k),Vector2(offset+t,row[0]+offset),f[2],shade)
    if i>0:join((section.size()-1)*2,1)

func pier(x):
 turning(x,Z,FOOT,48,1.101,.936)
 turning(x,Z,BELL,48,1.13,.35)
 var section=[]
 for i in 8:
  var a=i/7.
  section.append([.391+a*2.091,.149-.021*a+.004*sin(a*PI),STONE,.61])
 turning(x,Z,section,32,1.114)
 for i in 8:
  var angle=TAU*i/8.
  var px=x+cos(angle)*.138
  var pz=Z+sin(angle)*.157
  var tone=.68 if i%2==0 else .89
  var profile=[
   [.328,.023,STONE,.59],[.344,.043,STONE,.73],[.365,.056,STONE,.82],
   [.387,.052,STONE,.72],[.404,.038,GILT,.84],[.417,.039,STONE,.94],
   [.427,.034,STONE,.84],[.81,.036,STONE,.83],[1.38,.035,STONE,.83],
   [1.938,.031,STONE,.81],[2.377,.029,GILT,.8],[2.392,.035,STONE,.61],
   [2.414,.04,STONE,.87],[2.447,.037,STONE,.91],[2.477,.033,STONE,.65]]
  turning(px,pz,profile,14,1.051,.0,tone)

# Cast ribs of blackened wood with a narrow gilded ridge on each side.
# Keep the central bay unobstructed below the pendant.
func sprout(x,line,a,b,finish=WOOD,z=.0,count=14,groove=false):
 var m=line
 var side_count=10 if groove else 8
 for i in count+1:
  var t=i/float(count)
  var q=1.-t
  var p=m[0]*q*q*q+m[1]*(3.*t*q*q)+m[2]*(3.*q*t*t)+m[3]*t*t*t
  var d=(m[1]-m[0])*q*q+2.*(m[2]-m[1])*q*t+(m[3]-m[2])*t*t
  var flat_dir=Vector3(-d.y,d.x,0).normalized()
  var base=Vector3(p.x+x,p.y,Z+z)
  var w=lerpf(a,b,t)
  for j in side_count+1:
   var u=j/float(side_count)
   var c=cos(u*TAU)
   var s=sin(u*TAU)
   var ray=flat_dir*c+DEPTH*s
   var foot=base+flat_dir*(w*c)+DEPTH*(w*1.342*s)
   vertex(foot,ray,Vector2(t,u),Vector2(t*.42,u*.193),finish,.847)
   if i>0 and j>0:join(side_count+1,j)
 if groove:
  for face in [-1.,1.]:
   var front=[]
   for j in 4:
    var v=lerpf(a,b,j/3.)
    front.append(line[j]+Vector2(.0,face*v*.017))
   sprout(x,front,a*.171,b*.16,GILT,z+face*minf(a,b)*1.32,count,false)

func frond(x,s,at,ctrl,end,diam,kind,relief=.0,groove=false):
 var v=Vector2(s,1.)
 sprout(x,[at*v,ctrl[0]*v,ctrl[1]*v,end*v],diam[0],diam[1],kind,relief,17,groove)

func lace(x):
 for s in [-1.,1.]:
  frond(x,s,Vector2(.0,3.774),[Vector2(.127,4.258),Vector2(.744,4.507)],Vector2(1.082,3.963),[.044,.054],WOOD,.0,true)
  frond(x,s,Vector2(.0,4.288),[Vector2(.038,4.632),Vector2(.348,4.861)],Vector2(.745,4.749),[.034,.026],WOOD,.0,true)
  frond(x,s,Vector2(.001,4.371),[Vector2(.0,4.87),Vector2(.432,4.983)],Vector2(.0,5.388),[.026,.031],WOOD,.0,true)
  frond(x,s,Vector2(.126,5.16),[Vector2(.193,5.077),Vector2(.387,5.037)],Vector2(.512,5.0),[.015,.021],WOOD)
  frond(x,s,Vector2(.661,4.246),[Vector2(.893,4.338),Vector2(.822,4.563)],Vector2(.812,4.756),[.022,.014],WOOD)
  frond(x,s,Vector2(.179,4.054),[Vector2(.321,4.319),Vector2(.133,4.424)],Vector2(.0,4.682),[.018,.011],WOOD)
  frond(x,s,Vector2(.008,4.827),[Vector2(.128,4.936),Vector2(.067,5.016)],Vector2(.0,5.107),[.014,.0065],GILT)
  frond(x,s,Vector2(.887,4.155),[Vector2(.747,4.05),Vector2(.711,3.942)],Vector2(.767,3.85),[.016,.003],GILT)
  frond(x,s,Vector2(.983,4.048),[Vector2(.842,4.041),Vector2(.774,3.985)],Vector2(.767,3.85),[.012,.004],GILT)
 var low=3.608 if x==.0 else .593
 turning(x,Z,[[low,.001,GILT,.98],[low+.089,.041,WOOD,.79],[low+.148,.043,GILT,.97],
  [low+.185,.05,WOOD,.8],[low+.22,.042,WOOD,.73],[3.866,.043,WOOD,.82],
  [3.981,.037,WOOD,.89],[4.382,.028,GILT,.94],[4.405,.033,WOOD,.69],
  [4.437,.028,WOOD,.71],[4.671,.015,GILT,.79],[4.869,.003,GILT,.91]],16,1.117)
 if x!=.0:
  for side in [-1.,1.]:
   var vertex_z=side*.047
   sprout(x,[Vector2(.0,.745),Vector2(.0,2.1),Vector2(.0,3.1),Vector2(.0,3.813)],.006,.004,GILT,vertex_z,4)
  for base in [.72,3.61]:
   turning(x,Z,[[base,.039,WOOD,.812],[base+.019,.059,GILT,.976],[base+.054,.054,WOOD,.93],
    [base+.119,.042,WOOD,.914]],14,1.083)
 for p in [[3.732,.079],[3.836,.058],[4.613,.047],[5.343,.044]]:
  var y=p[0]
  var w=p[1]
  turning(x,Z,[[y-1.08*w,.004,GILT,.89],[y-.36*w,w*.83,GILT,.96],[y+.196*w,w,GILT,.94],
   [y+w*.282,w*.86,GILT,.69],[y+w*.642,.031,GILT,.81]],12,1.163)


# A continuous plate covers the tops of the wall stones. The timber
# uprights above have a shoe and two metal pegs that bear on this plate.
func cornice():
 for s in [-1.,1.]:
  var trim=r.dark if s>0. else r.rock
  var base=Vector3(0,5.829,Z+s*.18)
  r.put(trim,base,Vector3(8.326,.232,.141))
  for k in [[-.131,.057,.124],[-.162,.018,.089],[.106,.047,.147],[.051,.024,.123]]:
   r.put(r.brass if k[1]<.04 else trim,base+Vector3(.0,k[0],s*.05),Vector3(8.348,k[1],k[2]))
  for j in 10:
   var x=(j-4.5)*.811
   var mid=Vector3(x,5.811,Z+s*.252)
   var pos=points.size()
   for uv in [Vector2(.0,.0),Vector2(1.,.0),Vector2(1.,1.),Vector2(.0,1.)]:
    vertex(mid+Vector3((uv.x-.5)*.807,(.5-uv.y)*.115,0.),DEPTH*s,uv,Vector2(x,uv.y*.129),KNOT,.513 if s>0. else .779)
   tri(pos,pos+1,pos+2)
   tri(pos,pos+2,pos+3)
  for i in 9:
   var x=(i-4)*.766
   var peg=Vector3(x,5.817,Z+s*.246)
   r.put(trim,peg,Vector3(.103,.193,.076))
   for h in [-.051,.051]:
    r.put(r.brass,peg+Vector3(.0,h,s*.038),Vector3(.026,.026,.022),"bead")


# Profiles are laid out from floor to coping, mirrored on the two
# elevations. The swans run upriver across the middle of each face.
const SILL_Z=-5.529
const SILL=[
 [.008,.185,STONE,.54],[.063,.189,STONE,.71],[.084,.169,STONE,.91],
 [.092,.154,STONE,.67],[.106,.127,STONE,.61],[.122,.132,STONE,.77],
 [.136,.143,STONE,.92],[.149,.148,STONE,.77],[.159,.138,STONE,.57],
 [.178,.126,SWANS,.83],[.408,.126,STONE,.47],[.42,.141,STONE,.78],
 [.432,.147,STONE,.88],[.447,.139,STONE,.54],[.461,.157,STONE,.71],
 [.481,.263,STONE,.67],[.494,.29,STONE,.57],[.506,.324,STONE,.78],
 [.517,.327,GILT,.54],[.525,.351,KNOT,.74],[.564,.351,STONE,.81],
 [.568,.362,STONE,.75],[.586,.369,STONE,.94],[.599,.363,STONE,.94],
 [.603,.336,STONE,.94],[.604,.151,STONE,.86],[.604,.0,STONE,.86]]

# A palm-width handrail. The runs of black walnut bear on the turned
# spindles. A thin, cast waterleaf strip follows the curved front edge.
const WOOD_CAP=[
 [1.013,.0,WOOD,.429],[1.013,.022,GILT,.693],[1.016,.028,WOOD,.814],
 [1.023,.031,WOOD,.762],[1.028,.028,GILT,.739],[1.031,.029,KNOT,.63],
 [1.051,.029,GILT,.747],[1.054,.03,WOOD,.683],[1.057,.035,WOOD,.839],
 [1.062,.039,GILT,.937],[1.066,.039,WOOD,.791],[1.072,.036,WOOD,.916],
 [1.076,.03,WOOD,.97],[1.079,.02,WOOD,.983],[1.081,.0,WOOD,.986]]
const SHOE=[
 [.599,.0,WOOD,.517],[.599,.034,GILT,.71],[.606,.036,GILT,.536],
 [.611,.034,WOOD,.759],[.62,.027,WOOD,.895],[.634,.027,GILT,.825],
 [.638,.032,WOOD,.864],[.642,.033,WOOD,.928],[.648,.027,WOOD,.923],
 [.649,.0,WOOD,.827]]

func trim(x,z,profile):
 var width=profile.size()-1
 for side in [-1.,1.]:
  for section in 8:
   for j in 5:
    var t=j*.25
    var along=x-1.182+.2955*(section+t)
    for k in width:
     var a=profile[k]
     var b=profile[k+1]
     var n=Vector3(.0,a[1]-b[1],side*(b[0]-a[0])).normalized()
     for i in 2:
      var f=profile[k+i]
      var p=Vector3(along,f[0],z+f[1]*side)
      var grain=Vector2(.68*along,1.742*(f[0]+f[1]*.66))
      vertex(p,n,Vector2(t,1.-i),grain,a[2],a[3])
     if j:join(width*2,1)

 # The balustrade is set outside the line of the columns. Both
 # cut ends are exposed and receive a narrow bronze ferrule.
 for signum in [-1.,1.]:
  for j in width:
   var base=points.size()
   for d in [[j,-1.],[j+1,-1.],[j+1,1.],[j,1.]]:
    var f=profile[d[0]]
    var p=Vector3(x+signum*1.182,f[0],z+d[1]*f[1])
    vertex(p,Vector3.RIGHT*signum,Vector2(.5,.5),Vector2(p.y,p.z),GILT,.659)
   tri(base,base+1,base+2)
   tri(base+2,base+3,base)

func sill(x):
 var size=SILL.size()-1
 for side in [-1.,1.]:
  for section in 2:
   var span=1.182
   var start=x+span*(section-1)
   var base=points.size()
   for i in 11:
    var t=i/10.
    var edge=-1 if i==0 else (1 if i==10 else 0)
    var u=t
    if i==1:u=.011
    elif i==9:u=.989
    var at=start+u*span
    for j in size:
     var row=SILL[j]
     var next=SILL[j+1]
     var normal=Vector3(.006*edge,row[1]-next[1],side*(next[0]-row[0])).normalized()
     for k in 2:
      var f=SILL[j+k]
      var depth=f[1]-absf(edge)*.008*minf(1.,f[1]*10.)
      var p=Vector3(at,f[0]-absf(edge)*.005*float(f[0]>.56),SILL_Z+side*depth)
      var grain=Vector2(u+.419*section,f[0]+f[1]*1.11)
      vertex(p,normal,Vector2(1.-u,1.-k),grain,row[2],row[3]*(1.-.26*absf(edge)))
     if i>0:join(size*2,j+1)
   # Close the two exposed returns after completing the profile.
   var dir=-1 if section==0 else 1
   var first=base+(0 if section==0 else 10*size*2)
   for j in size:
    var a=points[first+j*2]
    var b=points[first+j*2+1]
    var c=Vector3(b.x,b.y,SILL_Z)
    var d=Vector3(a.x,a.y,SILL_Z)
    flat(a,b,c,d,Vector3.RIGHT*dir,.64)
  var zz=SILL_Z+side*.124
  for shift in [-1.08,.0,1.08]:
   var p=Vector3(x+shift,.296,zz)
   r.put(r.rock,p,Vector3(.13,.316,.087))
   r.put(r.brass,p+DEPTH*side*.042,Vector3(.071,.159,.023),"orb")
 # Separate the stone and the brasswork. The rails sit on the outer
 # third so the pots can stand on the sheltered inner third.
 var baseline=SILL_Z-.199
 var dz=baseline-Z
 var width=.366
 trim(x,baseline,WOOD_CAP)
 trim(x,baseline,SHOE)
 for s in [-1.,1.]:
  var end=x+1.098*s
  turning(end,baseline,[[1.059,.022,GILT,.7],[1.083,.026,GILT,.97],
   [1.092,.021,WOOD,.88],[1.113,.032,WOOD,.96],[1.136,.024,GILT,.71],
   [1.15,.016,GILT,.84],[1.159,.0,GILT,.93]],13,1.077)
 for j in 7:
  var dx=x+(j-3)*width
  turning(dx,baseline,[[.622,.019,WOOD,.71],[.661,.027,GILT,.84],
   [.678,.019,WOOD,.7],[.876,.016,WOOD,.86],[.946,.02,GILT,.79],
   [1.019,.03,GILT,.85],[1.037,.027,WOOD,.98]],10,1.04)
  if j==6:continue
  dx+=.5*width
  for s in [-1.,1.]:
   sprout(dx,[Vector2(s*.178,.74),Vector2(s*.164,.88),Vector2(s*.086,.985),Vector2(.0,1.023)],.017,.018,WOOD,dz,8)
   sprout(dx,[Vector2(0.,.662),Vector2(s*.129,.745),Vector2(.094*s,.832),Vector2(0.,.916)],.01,.008,GILT,dz,9)
   sprout(dx,[Vector2(.0,.667),Vector2(.079*s,.707),Vector2(.121*s,.705),Vector2(s*.17,.695)],.008,.006,GILT,dz,7)
  r.put(r.gold,Vector3(dx,.653,baseline),Vector3(.077,.042,.034),"orb")
 for y in [.648,.697]:
  r.put(r.brass,Vector3(x,y,Z),Vector3(.116,.028,.116),"turned")

func build(room):
 r=room
 rng.seed=2569
 material=ShaderMaterial.new()
 material.shader=preload("res://arcade.gdshader")
 material.set_shader_parameter("pattern",preload("res://riverstone.png"))
 material.set_shader_parameter("limestone",preload("res://quarry.png"))
 material.set_shader_parameter("blocks",preload("res://medieval_blocks_03.jpg"))
 material.set_shader_parameter("branch",preload("res://wood_table_001.jpg"))
 r.mould.fit(r,"arcade",get_script(),[material,r.rock,r.brass,r.gold,r.dark],masonry)

func masonry():
 for x in [-2.62,.0,2.62]:
  arch(x)
  lace(x)
 cornice()
 close()
 for x in [-3.93,-1.31,1.31,3.93]:
  pier(x)
 for x in [-2.62,2.62]:sill(x)
 close()
