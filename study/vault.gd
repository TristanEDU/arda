extends RefCounted
## A pointed, four-bay vault. Each half-web is the intersection of two
## pointed barrels. Spring the east haunches higher beside the upper walk.
const WIDTH=4.616
const SPAN=2.65
const END=5.30
const CROWN=6.96
const RISERS=[-5.30,-2.65,0.,2.65,5.30]
const RIB=[
 [-.154,-.105],[-.154,.019],[-.136,.038],[-.129,.063],
 [-.124,.091],[-.109,.117],[-.081,.122],[-.065,.094],
 [-.049,.136],[-.042,.177],[-.023,.203],[.0,.21],
 [.023,.203],[.042,.177],[.049,.136],[.065,.094],
 [.081,.122],[.109,.117],[.124,.091],[.129,.063],
 [.136,.038],[.154,.019],[.154,-.105]]
var r
var timber
var molding
var metal
var crown
var plaster
var pipes={}
var carved
var shadow
var amber

func spring(side,z):
 # The two bays above the stair share a raised wall plate. Over the
 # stained glass and the turn of the stair it stays clear of a tall reader.
 if side<0:return 3.67
 return 3.67+2.109*smoothstep(-2.65,-.3,z)

func rise(q):
 q=clampf(q,0.,1.)
 return sqrt(q*(1.558-.558*q))

func height_at(x,z):
 var s=spring(signf(x),z)
 var q=1.-absf(x)/WIDTH
 var k=1.-absf(fposmod(z+END,SPAN)*2./SPAN-1.)
 var crosswise=rise(q)
 # A diagonal crease follows q == k, where the ribs meet the web.
 var cut=maxf(rise(k)-crosswise,0.)*.51
 return lerpf(s,CROWN,crosswise+cut)

func inside_at(x,z):
 var dx=height_at(x+.003,z)-height_at(x-.003,z)
 var dz=height_at(x,z+.003)-height_at(x,z-.003)
 return Vector3(dx,-.006,dz).normalized()

func collector(m):
 if pipes.has(m):return pipes[m]
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 pipes[m]=st
 return st

func finish():
 for mat in pipes:
  var st=pipes[mat]
  st.index()
  st.generate_tangents()
  var node=MeshInstance3D.new()
  node.mesh=st.commit()
  node.material_override=mat
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
  r.add_child(node)
 pipes.clear()

func web_vertex(st,p,side,end):
 var u=p.x/WIDTH
 # Tangent-space colour and wear continue up the shoulder of the arch.
 var arch=asin(u*.994)*WIDTH*.233
 var v=p.z*.27
 st.set_uv(Vector2(arch,v))
 var x=clampf(p.x,-WIDTH+.005,WIDTH-.005)
 var z=clampf(p.z,-END+.005,END-.005)
 if p.x==0.:x=side*.001
 if absf(fposmod(z+.011,SPAN)-.011)<.003:z+=end*.005
 st.set_normal(inside_at(x,z))
 st.add_vertex(p)

func web():
 var st=collector(plaster)
 # Mesh each quarter separately. Closer subdivisions at the spring give
 # a clean hand-worked outline even when inspected from the gallery.
 const N=18
 for bay in 4:
  var mid=-END+SPAN*(bay+.5)
  for side in [-1,1]:
   for end in [-1,1]:
    var grid=PackedVector3Array()
    for j in N+1:
     var z=mid+end*SPAN*.5*(1.-pow(float(j)/N,1.62))
     for i in N+1:
      var x=side*WIDTH*(1.-pow(float(i)/N,1.62))
      grid.append(Vector3(x,height_at(x,z),z))
    for j in N:
     for i in N:
      var a=j*(N+1)+i
      var b=a+1
      var c=a+N+2
      var d=a+N+1
      # In projected XZ the winding must face into the room.
      for n in ([a,d,c,a,c,b] if side*end>0 else [a,b,c,a,c,d]):
       web_vertex(st,grid[n],side,-end)

# Sweep a carved ogee profile around the same curves as the surfaces.
# Local section Y is positive toward the reader, X across the rib.
func rib(points,scale,accent=false):
 var ring=RIB.size()
 var path=[]
 var norm=[]
 var uv=[]
 var distance=0.
 for i in points.size():
  var p=points[i]
  var travel=points[maxi(0,i-1)].direction_to(points[mini(i+1,points.size()-1)])
  var side=travel.cross(Vector3.UP).normalized()
  var inward=travel.cross(side).normalized()
  if i:distance+=p.distance_to(points[i-1])
  for j in ring:
   var xy=RIB[j]
   var prev=RIB[maxi(0,j-1)]
   var next=RIB[mini(j+1,ring-1)]
   var n=(side*(prev[1]-next[1])+inward*(next[0]-prev[0])).normalized()
   path.append(p+scale*(side*xy[0]+inward*xy[1]))
   norm.append(n)
   uv.append(Vector2(float(j)/ring,distance*.46))
 for i in points.size()-1:
  for j in ring-1:
   var a=i*ring+j
   var part=timber
   if j in [0,1,20,21,6,15]:part=shadow
   elif j in [4,5,16,17]:part=molding
   elif j in [10,11]:part=metal if accent else crown
   var st=collector(part)
   for index in [a,a+1,a+ring+1,a,a+ring+1,a+ring]:
    st.set_uv(uv[index])
    st.set_normal(norm[index])
    st.add_vertex(path[index])

func half_arc(side,from_z,to_z,width,accent):
 var path=PackedVector3Array()
 for i in 24:
  var t=pow(i/23.,1.73)
  var x=side*WIDTH*(1.-t)
  if side<0 and from_z==0. and i<6:continue
  var z=lerpf(from_z,to_z,t)
  path.append(Vector3(x,height_at(x,z),z))
 rib(path,width,accent)

func boss(at,scale,drop):
 var d=Vector3.UP
 var span=Vector3.ONE*scale
 var y=0.
 for band in [[.254,.068,shadow],[.256,.031,metal],[.216,.067,crown],[.183,.046,amber],[.188,.029,metal],[.127,.062,shadow]]:
  var width=band[0]*2.
  var step=band[1]
  r.put(band[2],at-d*(y+step*.5)*scale,Vector3(width,step,width)*scale,"rod")
  y+=step
 r.put(metal,at-d*y*scale,Vector3(.202,.161,.202)*scale,"orb")
 for j in 10:
  var a=j*.2*PI
  var v=Vector3(sin(a),0,cos(a))
  var p=at+v*.177*scale-d*.174*scale
  var leaf=r.put(carved,p,Vector3(.065,.086,.253)*scale,"orb")
  leaf.rotation=Vector3(-.459,a,.0)
  r.put(amber,at+v*.212*scale-d*.099*scale,span*.036,"orb")
  var seal=r.put(crown,at+v*.127*scale-d*.298*scale,Vector3(.046,.043,.146)*scale,"orb")
  seal.rotation=Vector3(.368,a,0.)
  r.put(amber,at+v*.171*scale-d*.32*scale,span*.028,"orb")
 if drop:
  var top=at-d*(y+.03)*scale
  var chain_length=top.y-5.463
  var links=maxi(2,roundi(chain_length/.146))
  for i in links:
   var ring=r.put(metal,top-Vector3.UP*chain_length*(i+.5)/links,Vector3(.073,.144,.116),"ring")
   ring.rotation=Vector3(PI/2,(i%2)*PI*.5,.0)
  r.put(amber,Vector3(0,5.524,at.z),Vector3(.13,.096,.13),"rod")

func capital(side,z):
 var at=Vector3(side*WIDTH,spring(side,z)-.029,z)
 if side<0 and absf(z)<.2:
  for band in [[-.382,.21,.242],[-.269,.063,.317],[-.133,.206,.453],[.016,.086,.583]]:
   r.put(r.rock,at+Vector3(.053,band[0],0),Vector3(band[2],band[1],band[2]))
  return
 if r.lindens:return
 var high=side>0 and z>=-.25
 # Timber blocks rise from the old posts, or cantilever from the raised wall.
 if high:
  r.put(timber,at+Vector3(.235,.04,0),Vector3(1.099,.272,.409))
  r.beam(molding,at+Vector3(.773,-.407,0),at+Vector3(-.136,.058,0),.189)
  r.beam(timber,at+Vector3(.796,-.362,0),at+Vector3(-.091,.116,0),.223)
 else:
  for d in [-1,1]:
   r.put(molding,Vector3(side*4.428,1.93,z+.104*d),Vector3(.08,3.19,.08),"rod")
 for band in [[-.27,.054,.46,crown],[-.226,.029,.519,metal],[-.154,.118,.576,timber],
              [-.081,.056,.691,crown],[-.034,.027,.768,metal],[.017,.075,.825,molding],[.082,.053,.773,timber]]:
  r.put(band[3],at+Vector3.UP*band[0],Vector3(band[2],band[1],band[2]))
 for j in 7:
  var a=(j-3)*.404
  var dir=Vector3(-side*cos(a),0,sin(a))
  var p=at+dir*.318-Vector3.UP*.136
  var piece=r.put(carved,p,Vector3(.104,.312,.092),"orb")
  piece.quaternion=Quaternion(Vector3.UP,(Vector3.UP+.74*dir).normalized())
  r.put(metal,p+dir*.069+Vector3.UP*.042,Vector3(.055,.068,.055),"orb")

func formeret(side,edge,mid):
 var path=PackedVector3Array()
 for j in 17:
  var z=lerpf(edge,mid,pow(j/16.,1.89))
  path.append(Vector3(WIDTH*side,height_at(WIDTH*side,z),z))
 rib(path,.685,false)

func hang():
 for side in [-1,1]:
  r.put(r.rock,Vector3(side*5.515,6.634,0),Vector3(.35,1.546,11.45))
  r.put(timber,Vector3(side*5.059,5.987,0),Vector3(.97,.16,11.26))
  r.put(molding,Vector3(side*4.67,5.854,0),Vector3(.172,.29,10.69))
  for z in RISERS:
   capital(side,z)
   half_arc(side,z,z,1.234,true)
  for j in 4:
   var mid=(j-1.5)*SPAN
   for end in [-1,1]:
    var edge=mid+end*SPAN*.5
    half_arc(side,edge,mid,.735,false)
    formeret(side,edge,mid)
 # Close the two gables independently of the plaster shell. Stone over the
 # windows catches the late light from behind the viewer on the terrace.
 r.put(r.rock,Vector3(0,6.603,-5.482),Vector3(10.988,1.468,.228))
 r.put(r.rock,Vector3(0,6.62,5.608),Vector3(11.067,1.47,.236))
 for z in [-5.30,5.30]:
  var face=-signf(z)
  if z>0.:
   r.put(molding,Vector3(.0,5.69,z+face*.032),Vector3(9.04,.176,.209))
   r.put(metal,Vector3(.0,5.592,z+face*.088),Vector3(8.81,.023,.123))
  for i in 9:
   var x=(i-4)*.766
   var tall=height_at(x,z)-5.682
   if tall>.12:
    r.put(timber,Vector3(x,5.647+tall*.5,z),Vector3(.106,tall+.071,.24))
    if z>0.:r.put(molding,Vector3(x,5.761,z+face*.037),Vector3(.187,.201,.25))
 # A crest line through all nine junctions, secured by pendant bosses.
 for j in 4:
  var mid=(j-1.5)*SPAN
  rib(PackedVector3Array([Vector3(0,CROWN,mid-SPAN*.5),Vector3(0,CROWN,mid+SPAN*.5)]),.556,false)
  boss(Vector3(0,CROWN-.03,mid),.577,j==2)
 for z in RISERS:
  boss(Vector3(0,CROWN-.092,z),.917,false)

func fit(room):
 r=room
 timber=r.mat("916347","wood_table_001")
 shadow=r.mat("4e382d","wood_table_001")
 molding=r.mat("ba8964","wood_table_001")
 metal=r.worked("d5a868",.61)
 amber=r.gold
 carved=r.mat("d3a874","wood_table_001")
 crown=r.mat("b6845f","brown_leather")
 plaster=StandardMaterial3D.new()
 plaster.albedo_texture=preload("res://firmament.png")
 plaster.roughness=.948
 plaster.albedo_color=Color("e4ded6")
 plaster.normal_enabled=true
 plaster.normal_texture=preload("res://brown_leather_normal.jpg")
 plaster.normal_scale=.22
 # The casting omits the old timber on the carved version only.
 if !r.lindens:
  build()
  return
 r.mould.fit(r,"vault",get_script(),[timber,shadow,molding,metal,amber,carved,crown,plaster,r.rock],build)

func build():
 web()
 hang()
 finish()
