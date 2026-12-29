extends RefCounted

# Each bay keeps a single indexed mesh of books, including the rounded backs,
# coloured boards and the visible edges of individual bundles of sheets.
const EDGES=[.002,.14,.265,.391,.506,.629,.754,.871,.998]
const HIDES=["623e29","233525","53201d","8d7354","282b3a","543623","372d20","293e30",
 "c4a577","585225","50190e","703827","a48b6e","272528","9d5e3a","4e5458"]
var room
var origin
var axes
var binding
var palette=[]
var rng=RandomNumberGenerator.new()
var tier=0
var bay=0
var base
var tilt
var seed_ink
var linen
var run_height=.33
var run_style=0
var row_depth=.32
var surface
var count=0
var shelved=[]
var snug=0
var standing=0
var bookmarks=0

# Locations from the heads of the individual bindings. The V coordinates
# denote the crest of a physical sewing support, above the page block.
const SWIFT=[.001,.126,.251,.3745,.5,.625,.75,.873,.999]
# Rib centres in each painted field, measured from the top edge.
# Some hinges are wider than the stitched cords on the calf bindings.
const RIBS=[
 [.102,.339,.48,.636,.793],[.157,.355,.533,.69,.824],
 [.111,.288,.512,.666,.761],[.133,.227,.393,.536,.662,.793],
 [.115,.266,.486,.664,.821],[.16,.358,.616,.746,.869],
 [.15,.36,.489,.644,.819],[.113,.487,.643,.74,.891],
 [],[],[.046,.194,.37,.543,.725,.871],[],[],[],[.274,.697],[],
 [.198,.442,.623,.783],[.195,.371,.683],[],[.167,.495,.802],
 [],[.214,.363,.496,.645,.796],[],[],
 [.16,.34,.53,.746],[.178,.477,.777],[],[],[],[.166,.329,.49,.665,.834],[.268,.693],[],
 [],[.156,.335,.618,.802],[],[],[],[.142,.29,.423,.565,.704,.844],[.055,.949],[.162,.341,.626]]
const COLORS=["713422","253126","ad9778","774025","182533","452b21","635c42","815226"]
const DAY=[.001,.126,.251,.375,.5,.626,.751,.875,.999]
const STARS=[.001,.134,.257,.375,.5,.627,.749,.872,.999]
const JOURNALS=["34455a","86442b","c89665","536047","283955","98754a","812e1a","9e652c",
 "224832","241e1b","35496a","ddc498","661a21","49332a","0b484f","b47736"]
# The first three marks remain exactly where the original reader left them.
# The rest lie near the implements used when they were last consulted.
const RARITIES={
 0:{2:[1.040,22],3:[-.456,33]}, # the crescent, the sundial
 1:{2:[.275,26],3:[.910,35]},   # wheat and thrush beside the reading light
 2:{3:[-.376,38]},              # armillary above the charts
 3:{2:[.303,23],3:[-.660,17],4:[.094,31]} # the river, the swallow and the road
}
# Choose families of bindings, then set related volumes apart. The mended
# seams are much more recognizable than two pieces of untooled leather.
const CLOTH=[9,18,21,12,8,15,24,25,27,28,29,30]
const CALF=[0,1,2,3,4,5,6,7,10,11,13,14,16,19,20,32,34,36,37,39]
const SHELF=CLOTH+CALF
var current={}
var seen={}
var recent={}
var spent={}
var forms={}
var uniques={}
var far_back=0
var copies=0
var embossed=0
var bends=0
var ledger=PackedStringArray()

func stock(entry):
 var serial=RARITIES.get(bay,{}).get(tier,[])
 if !serial.is_empty() and absf(entry.at.x-serial[0])<.008 and entry.rotation.y.y>.99:
  return serial[1]
 # A few bindings belong to the upper gallery. There and at arm's
 # length, avoid the same drawing on the next row or in a close group.
 var j=absi(int(entry.seed*21937.+tier*57.+bay*467.))
 var cloth=sin(entry.seed*455.76+entry.at.x*69.7)>.11-.16*float(tier<4)
 var set1=CLOTH if cloth else CALF
 var old=entry.style
 var chosen=old
 var best=10000
 for offset in range(-1,SHELF.size()):
  var candidate=old if offset<0 else SHELF[(j+offset*13)%SHELF.size()]
  if candidate==old and offset>=0:continue
  if candidate==12 and bay!=0 and entry.rotation.y.y<.1:continue
  var score=0
  if seen.has(candidate):
   var n=ledger.size()-seen[candidate]
   if n<=7:continue
   score+=7 if n<=13 else 4
  if recent.has(candidate):
   for x in recent[candidate]:
    if absf(x-entry.at.x)<.36:score+=9
  if candidate not in set1:score+=2
  if candidate in [32,34]:
   if tier<3 or entry.w<.066 or candidate in spent:continue
  # A rather poor rebinding has left a few damp, scarred spines. Keep
  # the plain ones common and the expensive tooled ones out of stacks.
  if entry.rotation.y.y<.61 and candidate in [0,2,4,7,32,34,39]:score+=4
  if offset<0 and j%5!=0:score+=3
  if score<best:
   best=score
   chosen=candidate
   if best==0:break
 return chosen

func assign(entry):
 var style=stock(entry)
 if style in [32,34]:spent[style]=true
 seen[style]=ledger.size()
 if !current.has(style):current[style]=[]
 current[style].append(entry.at.x)
 # Dye the board and spine together. A faded calf binding is liable to
 # be a different colour from another cut from the same block.
 var warmth=sin(entry.seed*13.5)
 var dye=Color(1.+.174*warmth,1.+.113*cos(34.*entry.seed),1.-.215*warmth,1.)
 entry.hide=Color(palette[style]*dye*lerpf(.807,1.32,entry.age),1.)
 entry.tint=Color(entry.tint*dye*(1.35 if style>=24 else 1.05),1.)
 if style>=16:far_back+=1
 uniques[style]=true
 entry.style=style
 copies+=1
 ledger.append(str(style))
 if !RIBS[style].is_empty():embossed+=1

func casework(r,x,z,tiers=9,framed=false):
 room=r
 var side=signf(x)
 axes=Basis(Vector3.UP,-side*PI*.5)
 origin=Vector3(x,0,z)
 # Two high cases in the west, two in the east and a lower run under the stair.
 bay=1 if z>0. else 0
 if x>0:bay=2+(0 if z< -3. else (1 if z<0. else 2))
 rng.seed=80732+bay*9167
 for hue in HIDES+COLORS+JOURNALS:palette.append(Color(hue).srgb_to_linear())
 binding=ShaderMaterial.new()
 binding.shader=preload("res://quire.gdshader")
 binding.set_shader_parameter("tooling",preload("res://bindings.png"))
 binding.set_shader_parameter("crossing",preload("res://swiftstitch.png"))
 binding.set_shader_parameter("records",preload("res://rebound.png"))
 binding.set_shader_parameter("notes",preload("res://fieldslips.png"))
 binding.set_shader_parameter("journals",preload("res://daybooks.png"))
 binding.set_shader_parameter("observatory",preload("res://sidereal.png"))
 binding.set_shader_parameter("calf",preload("res://brown_leather.jpg"))
 binding.set_shader_parameter("nap",preload("res://brown_leather_normal.jpg"))
 surface=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var top=.49*tiers+.31
 box(r.dark,Vector3(0,top*.5,0),Vector3(2.38,top,.115))
 if !framed:
  for sign_x in [-1,1]:
   var dx=sign_x*1.17
   box(r.oak,Vector3(dx,top*.5,.228),Vector3(.146,top,.46))
   for u in [-.048,.048]:
    box(r.dark,Vector3(dx+u,top*.5,.471),Vector3(.028,top-.02,.038))
   box(r.brass,Vector3(dx,top*.51,.465),Vector3(.009,top-.11,.016))
   for y in [.23,.31,top-.31,top-.18]:
    box(r.oak,Vector3(dx,y,.43),Vector3(.208,.059,.14))
  for j in 4:
   box(r.oak if j%2 else r.dark,Vector3(0,top-.18+j*.051,.245),Vector3(2.54,.06,.52+.058*j))
  box(r.dark,Vector3(0,.111,.215),Vector3(2.42,.222,.54))
 for i in range(tiers+1):
  var y=.236+i*.49
  if !framed:
   box(r.oak,Vector3(0,y,.206),Vector3(2.34,.061,.5))
   box(r.dark,Vector3(0,y-.027,.451),Vector3(2.35,.026,.048))
   box(r.brass,Vector3(0,y+.009,.456),Vector3(2.34,.006,.006))
  if i<tiers:row(y+.031,i)
 # The global seed also positions objects elsewhere in the study. Keep
 # the exact layout pass and all of its random draws on the main thread.
 # Only reuse the immutable vertices before the current light is applied.
 var arrays=bound_volume()
 if "--objects" in OS.get_cmdline_user_args():print("BOOKCASE ",bay," leaning ",snug," upright ",standing," bookmarks ",bookmarks)
 if "--objects" in OS.get_cmdline_user_args():
  print("BOUND ",bay," books ",copies," styles ",uniques.size()," detailed ",far_back," on cords ",embossed," patches ",bends)
 var backs=MeshInstance3D.new()
 var shape=ArrayMesh.new()
 preload("res://joinery.gd").prepare(arrays,shape,"res://library.gd",bay,Transform3D(axes,origin))
 shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 if "--objects" in OS.get_cmdline_user_args():print("CASE ",bay," ",arrays[Mesh.ARRAY_VERTEX].size())
 room.shelves_light.append(binding)
 backs.mesh=shape
 backs.material_override=binding
 backs.transform=Transform3D(axes,origin)
 room.add_child(backs)

func box(m,pos,scale3,basis=Basis.IDENTITY):
 var node=room.put(m,origin+axes*pos,scale3)
 node.basis=axes*basis*Basis.from_scale(scale3)
 return node

# Shelf coordinates use +Z for the reader, +Y for the head of an upright volume.
func vertex(v,normal,uv,dye,category):
 surface.set_color(dye)
 surface.set_uv(uv)
 surface.set_uv2(Vector2(category,seed_ink))
 surface.set_normal(tilt*normal)
 surface.add_vertex(base+tilt*v)
 count+=1

func quad(p,u,v,n,shade,part=2.):
 var i=count
 vertex(p,n,Vector2(0,0),shade,part)
 vertex(p+u,n,Vector2(1,0),shade,part)
 vertex(p+v,n,Vector2(0,1),shade,part)
 vertex(p+u+v,n,Vector2(1,1),shade,part)
 for off in ([0,1,2,1,3,2] if u.cross(v).dot(n)<0. else [0,2,1,1,2,3]):
  surface.add_index(i+off)

# A thin skin wraps a pressed board. The fore corners are worn away,
# the hinge butts against the curved back. The flat at the bottom remains
# in contact with the shelf for the full length of its supporting edge.
func board(p,n,edge,d,h,shade):
 var cut=.0032+.0024*(.5+.5*sin(seed_ink*3.87+n.x))
 var bevel=minf(.00125,.39*edge)
 var corners=[Vector2(0.,0.),Vector2(d*.46,0.),Vector2(d-cut,0.),
  Vector2(d,cut),Vector2(d,h*.53),Vector2(d,h-cut),
  Vector2(d-cut,h),Vector2(d*.46,h),Vector2(0.,h),Vector2(0.,h*.5)]
 var size=corners.size()
 var middle=Vector2(d*.5,h*.5)
 var first=count
 vertex(p+Vector3(0.,h*.5,-d*.5),n,Vector2(.5,.5),shade,7.)
 for k in size:
  var a=corners[k]
  var next=corners[(k+1)%size]-a
  var prev=a-corners[(k+size-1)%size]
  var tangent=next.normalized()+prev.normalized()
  var near=Vector2(tangent.y,-tangent.x).normalized()
  var side=Vector3(0.,near.y,-near.x)
  var inner=a.lerp(middle,.167)
  var lip=a-Vector2(0. if a.x<.0001 else near.x,near.y)*bevel
  vertex(p+Vector3(0.,inner.y,-inner.x),n,inner/Vector2(d,h),shade,7.)
  vertex(p+Vector3(0.,lip.y,-lip.x),n,lip/Vector2(d,h),shade,7.)
  vertex(p+Vector3(0.,a.y,-a.x)-n*bevel,(side+n*.19).normalized(),a/Vector2(d,h),shade,7.)
  vertex(p+Vector3(0.,a.y,-a.x)-n*edge,side,a/Vector2(d,h),shade,7.)
  var i=first+1+k*4
  var j=first+1+((k+1)%size)*4
  if n.x<0.:
   var swap=i
   i=j
   j=swap
  surface.add_index(first)
  surface.add_index(j)
  surface.add_index(i)
  for l in 3:
   for f in [i,j,i+1,i+1,j,j+1]:surface.add_index(f+l)
 # Inside is only visible along the two narrow gaps adjacent to the leaves.
 var depth=Vector3.FORWARD*(d-cut)
 quad(p-n*edge,depth,Vector3.UP*h,-n,shade)

func slats(w,h,d,tint):
 # Slightly proud boards with separate leaves. Only the exposed faces
 # carry paper. The spine turns over the boards along the front.
 var edge=minf(.0044,w*.097)
 var top=Vector3.FORWARD*d
 for signum in [-1.,1.]:
  var n=Vector3.RIGHT*signum
  var p=n*w*.5+Vector3.FORWARD*.001
  board(p,n,edge,d,h,tint)
 var leaf=Vector3.RIGHT*(w-2.*edge)
 var start=-leaf*.5+Vector3.UP*.004
 var lifted=Vector3.UP*(h-.008)
 var deep=top+Vector3.BACK*.005
 quad(start,lifted,leaf,Vector3.BACK,tint)
 quad(start+lifted,deep,leaf,Vector3.UP,linen,3.)
 quad(start+deep,lifted,leaf,Vector3.FORWARD,linen,3.)
 quad(start,deep,leaf,Vector3.DOWN,linen,3.)

func profile(style):
 # The upper shelves still need a silhouette at the gallery. Sample
 # fewer points around the cord, with the same centre and height.
 var near=tier<5 or (bay>=3 and tier>=7)
 var key=style if near else style+RIBS.size()
 if forms.has(key):return forms[key]
 var raw=PackedVector2Array([Vector2(0.,-.29),Vector2(.007,.49),Vector2(.022,-.115)])
 var strip=RIBS[style]
 for cord in strip:
  var t=(.994-cord)/.988
  var half=.0114 if strip.size()>=5 else .018
  if style==19:half=.046
  if style==25:half=.034
  if style==38:half=.042
  if style in [24,29,39]:half=.009
  var rise=.59 if style in [3,14,19] else 1.
  if t-half*1.32<.023 or t+half*1.32>.977:continue
  raw.append(Vector2(t-half*1.31,-.081))
  if near:raw.append(Vector2(t-half*.73,.51*rise))
  raw.append(Vector2(t,rise))
  if near:raw.append(Vector2(t+half*.74,.478*rise))
  raw.append(Vector2(t+half*1.31,-.092))
 raw.append(Vector2(.976,-.12))
 raw.append(Vector2(.992,.548))
 raw.append(Vector2(1.,-.217))
 var sorted=Array(raw)
 sorted.sort_custom(func(a,b):return a.x<b.x)
 var levels=PackedVector2Array()
 var before=0.
 for pair in sorted:
  var divisions=maxi(1,ceili((pair.x-before)/(.163 if near else .24)))
  for j in range(1,divisions):levels.append(Vector2(lerpf(before,pair.x,float(j)/divisions),0.))
  levels.append(pair)
  before=pair.x
 forms[key]=levels
 return levels

func back(w,h,style,tint,cover):
 var group=style>>3
 var field=style%8
 var limits=[EDGES,[],SWIFT,DAY,STARS][group]
 var low=(limits[field] if group!=1 else field*.125)+.004
 var high=(limits[field+1] if group!=1 else (field+1)*.125)-.004
 var material=[.0,1.,4.,5.,6.][group]
 var sway=sin(seed_ink)*w*.047
 var extent=.32 if style in [8,9,12,15,18,22,24,26,27,28,29,31] else .55
 var warp=minf(.0039,w*.047)*sin(seed_ink*6.01)
 var height=minf(.00368,w*.042)*lerpf(.743,1.071,.5+.5*cos(seed_ink*33.))
 var segments=8 if tier<5 else 6
 var crest=1.24
 var front=profile(style)
 var n=front.size()
 var start=count
 var prior=[]
 var last=[]
 var guard=Vector2.ZERO
 for k in range(segments+1):
  var u=float(k)/segments
  var theta=(u-.5)*2.*crest
  var side=sin(theta)/sin(crest)
  var x=side*.5*w
  var fold=maxf(0.,1.-side*side)
  var roundness=(cos(theta)-cos(crest))*w*extent*.5
  var line=PackedVector3Array()
  for point in front:
   var t=point.x
   var seam=t*t*(3.-2.*t)
   var base_line=h*t+fold*(sway*seam+.00036*(1.-t))
   var rise=point.y*height
   var bend=warp*sin(PI*t)
   var crimp=.00064*sin(6.24*t+seed_ink*3.+side*2.)*sin(PI*t)
   line.append(Vector3(x,base_line,roundness-.001+fold*(rise+bend+crimp)))
  for j in n:
   var p=line[j]
   if p.y>h*.44:guard=guard.max(Vector2(p.z,p.y-h))
   var cos_y=line[mini(n-1,j+1)]-line[maxi(0,j-1)]
   var dx=-tan(theta)*extent*sin(crest)
   if fold>.002:dx-=4.*side*(p.z-roundness+.001)/(w*fold)
   var across=Vector3(1.,0.,dx)
   var normal=across.cross(cos_y).normalized()
   var uv=Vector2(lerpf(low,high,u),.994-.988*front[j].x)
   vertex(p,normal,uv,tint,material)
   if k and j:
    var i=start+(k-1)*n+j-1
    for a in [0,1,n,1,n+1,n]:surface.add_index(i+a)
  prior.append(line[0])
  last.append(line[n-1])
 start=count
 # The headcaps tuck into the board, separately lit from the raised cords.
 for k in range(segments+1):
  var u=float(k)/segments
  var x=last[k].x
  vertex(last[k],Vector3.UP,Vector2(u,0.),cover,2.)
  vertex(Vector3(x,h,-.001),Vector3.UP,Vector2(u,1.),cover,2.)
  vertex(prior[k],Vector3.DOWN,Vector2(u,0.),cover,2.)
  vertex(Vector3(x,0.,-.001),Vector3.DOWN,Vector2(u,1.),cover,2.)
  if k:
   for a in [0,1,4,1,5,4,2,6,3,3,6,7]:surface.add_index(start+(k-1)*4+a)
 bends+=n*segments
 return guard

func book(style,at,w,h,d,rotation,visible_here):
 # Keep the room-wide plan stable. The book palette and its repairs use
 # a separate seed, so adding a bookmark cannot move a tree or floorboard.
 var wear=randf_range(.46,.98)
 var red=randf_range(.84,1.07)
 var blue=randf_range(.83,1.08)
 if !visible_here:return
 var crease=rng.randf_range(.0,TAU)
 var aged=rng.randf_range(.417,.785)
 var dye=Color(red,1.,blue)*lerpf(.518,1.125,wear)
 var cover=palette[style]*rng.randf_range(.726,1.07)
 shelved.append({"style":style,"at":at,"w":w,"h":h,"d":d,"rotation":rotation,
  "age":aged,"seed":crease,"tint":Color(dye,1.),"hide":Color(cover,1.)})

func stand(y):
 # A leaning volume rotates about the corner on the shelf. Fit its
 # right board to the next vertical board, even if the latter is shorter.
 # At a gap, or beside a horizontal stack, stand it upright instead.
 var neighbour=null
 for j in range(shelved.size()-1,-1,-1):
  var entry=shelved[j]
  base=entry.at
  tilt=entry.rotation
  var rise=tilt.y.x
  if rise>.001 and rise<.6:
   base.y=y
   var contact=false
   if neighbour and neighbour.rotation.y.is_equal_approx(Vector3.UP):
    var side=neighbour.at.x-.5*neighbour.w
    var dx=side-base.x
    var run=entry.w*.5*tilt.y.y+rise*minf(entry.h,neighbour.h/tilt.y.y)
    var slip=dx-run
    if slip>=-.00001 and slip<.056:
     base.x+=slip
     base.y+=.5*entry.w*rise
     contact=true
   if !contact:tilt=Basis.IDENTITY
   if contact:
    snug+=1
    var corner=base.y-.5*entry.w*rise
    var hit=minf(neighbour.h,entry.h*tilt.y.y)*rise/tilt.y.y+tilt.y.y*entry.w*.5
    if absf(corner-y)>.00001 or absf(base.x+hit-neighbour.at.x+.5*neighbour.w)>.00001:
     push_error("Unsupported book")
   else:standing+=1
   entry.at=base
   entry.rotation=tilt
  var exposed=tilt.y.y<.1 and (!neighbour or neighbour.rotation.y.y>.1 or absf(neighbour.at.x-base.x)>.246)
  neighbour=entry
  assign(entry)
  if "--objects" in OS.get_cmdline_user_args():
   print("LEAF %d %d %d %.4f %.4f %.4f %.4f %.4f %.4f %.4f" % [bay,tier,entry.style,base.x,base.y,base.z,entry.w,entry.h,entry.d,tilt.y.y])
  seed_ink=entry.seed
  linen=Color(entry.age,entry.age*.79,entry.age*.528)
  slats(entry.w,entry.h,entry.d,entry.hide)
  var guard=back(entry.w,entry.h,entry.style,entry.tint,entry.hide)
  if exposed:loose(entry.w,entry.h)
  if tier<5 and tilt.y.y>.999 and entry.w>.057 and entry.h<.381 and sin(seed_ink*19.)>.835:
   tuck(entry.w,entry.h,entry.style,guard)
   bookmarks+=1
 if "--objects" in OS.get_cmdline_user_args():
  print("ROW ",bay," ",tier," ",",".join(ledger))
 ledger.clear()
 recent=current
 current={}
 seen.clear()
 shelved.clear()

# Loose field studies. The rear of each sheet lies on the top board of a
# particular stack. Its length follows the curve over the back of the book.
const SLIPS={
 1:[2,.5887,0,.094,.061,.47,-.082],
 0:[2,.0642,1,.087,.047,.593,.071],
 2:[2,-.3423,2,.103,.054,.42,-.127],
 3:[4,.3114,3,.091,.062,.56,.052]
}

func loose(w,h):
 var note=SLIPS.get(bay,[])
 if note.is_empty() or tier!=note[0] or absf(base.x-note[1])>.0005:return
 var field=note[2]
 var width=note[3]
 var radius=note[4]
 var center=note[5]*h
 var twist=note[6]
 var cols=20
 var rows=41
 var tail=width*(1.16-.048*field)
 var support=0
 var ink=PackedVector3Array()
 for v in rows+1:
  var t=float(v)/rows
  var free=smoothstep(.27,1.,t)
  for u in cols+1:
   var s=float(u)/cols
   var lateral=(s-.5)*width
   var length=width*3.*t-tail+lateral*twist
   var turn=clampf(length/radius,0.,PI*.5)
   var drop=maxf(0.,length-radius*PI*.5)
   var rim=pow(absf(2.*s-1.),4.)
   var wave=sin(6.7*s+seed_ink+3.1*t)
   var lifted=.00047+.00121*rim+.00037*wave
   # Slightly cupped surface, with one raised corner at the exposed end.
   var fold=smoothstep(.885,1.,t)*smoothstep(.74,1.,s)
   var x=-w*.5+radius*(1.-cos(turn))+drop-lifted*cos(turn)
   var y=center+lateral+twist*width*(t-.5)-fold*.011
   var z=minf(0.,length)+radius*sin(turn)+lifted*sin(turn)
   z+=free*(.0031*wave+.003*rim+drop*.103)+.016*fold
   if length<-.02 and lifted<.001:support+=1
   ink.append(Vector3(x,y,z))
 var start=count
 for v in rows+1:
  var t=float(v)/rows
  for u in cols+1:
   var s=float(u)/cols
   var idx=v*(cols+1)+u
   var east=ink[idx+mini(1,cols-u)]-ink[idx-mini(1,u)]
   var south=ink[idx+mini(1,rows-v)*(cols+1)]-ink[idx-mini(1,v)*(cols+1)]
   var mark=.89+.071*sin(seed_ink+6.*s+4.*t)
   vertex(ink[idx],south.cross(east).normalized(),Vector2((field+lerpf(.012,.988,s))*.25,lerpf(.006,.994,t)),Color(mark,mark*.973,mark*.947),8.)
   if u and v:
    var b=start+idx-cols-2
    for off in [0,1,cols+1,1,cols+2,cols+1]:surface.add_index(b+off)
 if "--objects" in OS.get_cmdline_user_args():
  var tip=base+tilt*ink[rows*(cols+1)+(cols>>1)]
  print("PAPER %d %d %d %d %.5f %.5f %.5f" % [bay,tier,field,support,tip.x,tip.y,tip.z])

# A narrow ribbon comes out from between the leaves. It folds over the
# real height of the headcap and hangs clear of the outermost sewing rib.
func tuck(w,h,style,guard):
 var shades=["99321e","bb7431","11514b","b77945","36334e","552633","675422"]
 var strip=Color(shades[(style+int(seed_ink*7.))%shades.size()]).srgb_to_linear()
 var reach=guard.x+.0023
 var crown=maxf(.0004,guard.y)+.001
 var bend=sin(seed_ink*6.)
 var head=.007*bend
 var fall=h*(.237+.108*cos(seed_ink*3.))
 var radius=minf(.0094,reach*.764)
 var half=minf(.011,.124*w)*(.883+.11*bend)
 var cols=10
 var steps=23
 var line=PackedVector3Array([
  Vector3(head,h-.012,-.061),Vector3(head,h-.002,-.059),Vector3(head,h+.0006,-.056),
  Vector3(head,h+.0009,-.051),Vector3(head,h+.00057,-.033),Vector3(head,h+crown,-.009)])
 for j in range(10):
  var a=j*(PI/18.)
  line.append(Vector3(head,h+crown+radius*(cos(a)-1.),reach-radius+radius*sin(a)))
 for j in range(1,steps+1):
  var t=float(j)/steps
  var ease=smoothstep(0.,1.,t)
  line.append(Vector3(head+.004*bend*ease+.001*sin(t*PI*1.64),
   h+crown-radius-t*fall,reach+.00147*sin(PI*t)+.0037*ease))
 var points=PackedVector3Array()
 var length=PackedFloat32Array([0.])
 var lowest=1.
 var foot=line.size()-1
 for j in line.size():
  var t=clampf(float(j-15)/steps,0.,1.)
  var down=line[mini(foot,j+1)]-line[maxi(0,j-1)]
  var up=down.cross(Vector3.RIGHT).normalized()
  if j:length.append(length[-1]+(line[j]-line[j-1]).length())
  for i in cols+1:
   var u=2.*i/cols-1.
   var edge=pow(absf(u),6.)
   var angle=.36*smoothstep(.27,1.,t)*sin(seed_ink*6.+t*4.)
   var ridge=.00046*cos(6.313*u+seed_ink+8.*t)
   var sag=.00052*edge+ridge+.00033*cos(3.43*u+seed_ink)
   var nick=maxf(0.,1.-absf(u+.08*bend))
   var tip=.00863*nick+.0023*u*bend+.00092*sin(i*16.+seed_ink)
   var hem=smoothstep(.275,1.,t)
   var along=Vector3.RIGHT*(u*half*cos(angle))
   var outward=up*(sag+u*half*sin(angle))
   var spot=line[j]+along+outward+Vector3.UP*tip*hem
   points.append(spot)
   if j>=15:lowest=minf(lowest,spot.z-guard.x)
 if lowest<.0001:push_error("Ribbon cuts the raised cords")
 var start=count
 for j in line.size():
  for i in cols+1:
   var k=j*(cols+1)+i
   var east=points[k+mini(1,cols-i)]-points[k-mini(1,i)]
   var south=points[k+mini(1,foot-j)*(cols+1)]-points[k-mini(1,j)*(cols+1)]
   if j>17 and south.y>-.00055:push_error("Bunched silk")
   var uv=Vector2(float(i)/cols,(length[-1]-length[j])/(2.*half))
   vertex(points[k],south.cross(east).normalized(),uv,strip,9.)
   if j and i:
    var b=start+k-cols-2
    for off in [0,1,cols+1,1,cols+2,cols+1]:surface.add_index(b+off)
 if "--objects" in OS.get_cmdline_user_args():
  print("SILK %.6f %.6f %.6f" % [lowest,half*2.,crown])

# Broad working spaces are cut between the runs after laying out books.
# Intersecting a gap removes the whole volume, including a leaning one.
const GAPS={
 0:{1:[Vector2(-.715,-.131)],3:[Vector2(.406,.906)],6:[Vector2(-.888,-.523)]},
 1:{1:[Vector2(.128,.68)],2:[Vector2(-.744,-.14)],4:[Vector2(.513,.925)]},
 2:{0:[Vector2(-.182,.38)],3:[Vector2(-.855,-.49)],5:[Vector2(.28,.75)]},
 3:{0:[Vector2(-.672,-.041)],2:[Vector2(-.941,-.432),Vector2(-.205,.242),Vector2(.472,.962)],
    3:[Vector2(-.582,-.178),Vector2(.224,.592)],5:[Vector2(-.876,-.328)]}
}
func kept(y,i,a,b):
 if y>=4.8:return false
 for gap in GAPS.get(bay,{}).get(i,[]):
  if a<gap.y+.008 and b>gap.x-.008:return false
 return true

# A matching set shares height, wear and one binding. Older volumes and
# mended records are more frequent on the lower shelves and near the doors.
func select_spine(ornate):
 var cloth=[.45,.784,.496,.653,.53][bay]+(.09 if tier<3 else -.119)
 if rng.randf()>cloth:return ornate
 return 8+rng.randi_range(0,7)

func row(y,i):
 var cursor=-1.09
 var last_style=-1
 var volume=0
 var together=false
 tier=i
 while cursor<1.01:
  var available=1.088-cursor
  if available>.46 and randf()<.16 and volume==0:
   var height=y
   var keep=kept(y,i,cursor,cursor+.46)
   for j in range(randi_range(2,5)):
    var w=randf_range(.048,.076)
    var h=randf_range(.297,.396)
    var angle=randf_range(-.14,.14)*.591
    var rot=Basis(Vector3.UP,angle)*Basis(Vector3.BACK,-PI*.5)
    var pattern=select_spine(randi()%8)
    var p=Vector3(cursor+.229,height+w*.5,randf_range(.377,.455)-.125)
    p-=rot*Vector3(0,h*.5,-.125)
    book(pattern,p,w,h,.25,rot,keep and height+w-y<.391)
    height+=w
   cursor+=.467
   continue
  if !volume:
   volume=randi_range(2,5) if randf()<.27 else 1
   last_style=(last_style+randi_range(1,7))%8
   run_style=select_spine(last_style)
   run_height=rng.randf_range(.251,.389)
   row_depth=rng.randf_range(.354,.441)
   together=volume>1
  var h=randf_range(.237,.423)
  var w=minf(randf_range(.046,.112),available-.005)
  if i==0:h*=.98
  var slope=0.
  if volume==1 and available>.29 and randf()<.16:
   slope=randf_range(.14,.44)
  var rot=Basis(Vector3.BACK,-slope)
  var front=randf_range(.369,.443)
  var depth=randf_range(.22,.288)
  var reach=cursor+w+sin(slope)*h
  var actual=lerpf(h,run_height,.927 if together and slope==.0 else .0)
  if together:front=lerpf(front,row_depth,.834)
  # The short apron below the next board projects over the last inch.
  var max_h=(.391-w*sin(slope))/cos(slope)
  actual=minf(actual,max_h)
  var p=Vector3(cursor+w*.5,y+w*.5*sin(slope),front)
  book(run_style,p,w,actual,depth,rot,kept(y,i,cursor,reach))
  cursor=reach+randf_range(.001,.008)
  volume-=1
 orders.append([y,i,shelved])
 shelved=[]

var orders=[]
static var collect:Callable

func bound_volume():
 var flags=OS.get_cmdline_user_args()
 var layout=HashingContext.new()
 layout.start(HashingContext.HASH_SHA256)
 layout.update(var_to_bytes([Engine.get_version_info().hex,FileAccess.get_sha256("res://library.gd"),bay,orders]))
 var stamp=layout.finish()
 if !collect.is_valid() and !"--objects" in flags and !"--fresh-meshes" in flags:
  var src=FileAccess.open("res://bindings/%d.sewn"%bay,FileAccess.READ)
  if src and src.get_length()>44 and src.get_length()<=12*1024*1024 and src.get_buffer(32)==stamp:
   var n=src.get_32()
   if n>256 and n<=12*1024*1024:
    var raw=src.get_buffer(src.get_length()-36).decompress(n,FileAccess.COMPRESSION_ZSTD)
    if raw.size()==n:
     var result=bytes_to_var(raw)
     if result is Array and result.size()==Mesh.ARRAY_MAX:
      if flags.has("--test"):print("BOUND_VOLUME ",bay)
      return result
 for order in orders:
  tier=order[1]
  shelved=order[2]
  stand(order[0])
 var arrays=surface.commit_to_arrays()
 if collect.is_valid():collect.call(bay,stamp,arrays)
 return arrays
