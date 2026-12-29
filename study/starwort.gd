extends RefCounted
## The cut stems on the sill came from the flowering pots on the terrace.
## One surface per spray. The wind field is continuous at the joints.
const UP=Vector3.UP
const VASE=Vector3(2.113,.604,-5.404)
const HEIGHT=.323
var rng=RandomNumberGenerator.new()
var r
var material
var batch
var low=Color("364327").srgb_to_linear()
var high=Color("94a058").srgb_to_linear()
var honey=Color("d88b2d").srgb_to_linear()
var pollen=Color("fad371").srgb_to_linear()

func begin():
 batch=SurfaceTool.new()
 batch.begin(Mesh.PRIMITIVE_TRIANGLES)

func finish():
 batch.index()
 var n=MeshInstance3D.new()
 n.mesh=batch.commit()
 n.material_override=material
 n.extra_cull_margin=.04
 r.add_child(n)

func put(p,n,color,uv):
 batch.set_color(color)
 batch.set_normal(n)
 batch.set_uv(uv)
 batch.add_vertex(p)

func strip(a,b):
 for point in [a[0],b[0],b[1],b[1],a[1],a[0]]:
  put(point[0],point[1],point[2],point[3])

# Tube with shared, bevelled joints. Roots, fork tips, filaments and anthers
# use the same section so nothing can part as the wind changes.
func twig(nodes,radii,tints,sides=6):
 var x=Vector3.RIGHT
 var previous=[]
 for i in nodes.size():
  var y=(nodes[mini(nodes.size()-1,i+1)]-nodes[maxi(0,i-1)]).normalized()
  var z=x.cross(y).normalized()
  if z.length_squared()<.45:z=Vector3.BACK.cross(y).normalized()
  x=y.cross(z).normalized()
  var ring=[]
  for k in sides+1:
   var a=TAU*k/sides
   var n=x*cos(a)+z*sin(a)
   ring.append([nodes[i]+n*radii[i],n,tints[i],Vector2(-1.,.0)])
   if i and k:strip([previous[k-1],previous[k]],[ring[k-1],ring[k]])
  previous=ring

func organ(p,x,y,length,width,rise,fold,shade,tip,flat=false):
 var z=x.cross(y).normalized()
 var previous=[]
 var slant=rng.randf_range(-.18,.18)
 for j in 7:
  var t=j/6.
  var reach=(.014+.986*pow(maxf(.0,sin(PI*t)),.66))*(.574+.699*t)
  var row=[]
  for i in 5:
   var u=.5*i-1.
   var roll=absf(u)*fold*(1.-.502*t)+u*slant
   var d=t*(rise+.46)-.548*t*t+.16*sin(PI*t)
   var h=length*(d+reach*(roll+.025*cos(8.*u)))
   if flat:h=length*(.095*sin(t*PI)+.043*absf(u)*reach)
   var pos=p+x*(length*t)+y*h+z*(width*reach*u)
   var nx=rise+.46-1.096*t+.16*PI*cos(PI*t)
   var nz=length/width*(signf(u)*fold*(1.-.502*t)+slant)
   var normal=(y-x*nx-z*nz).normalized() if !flat else (y-x*.22*cos(PI*t)-z*.12*u).normalized()
   var dye=shade.lerp(tip,smoothstep(.06,.745,t))*(.865+.135*absf(u))
   row.append([pos,normal,dye,Vector2(.5+.5*u,t)])
   if i and j:strip([previous[i-1],previous[i]],[row[i-1],row[i]])
  previous=row

func bloom(p,y,w,tint,opening):
 var x=Vector3.BACK.cross(y).normalized()
 var z=x.cross(y).normalized()
 var turn=rng.randf_range(.0,PI)
 var base=honey.lerp(tint,.237)
 for i in 6:
  var theta=turn+TAU*i/6.+rng.randf_range(-.076,.076)
  var out=x*cos(theta)+z*sin(theta)
  var radius=w*rng.randf_range(.846,1.068)
  var uplift=opening+rng.randf_range(-.14,.17)+.16*(i%2)
  organ(p,out,y,radius,w*rng.randf_range(.25,.38),uplift,.107,base,tint*rng.randf_range(.792,1.022))
 twig([p-y*w*.085,p+y*w*.13,p+y*w*.238],[w*.09,w*.182,.0006],[low,honey,pollen])
 for i in 6:
  var theta=turn+TAU*i/6.
  var pin=p+(y*rng.randf_range(.28,.464)+(x*cos(theta)+z*sin(theta))*.169)*w
  twig([p,pin-y*.004,pin,pin+y*.004],[.00078,.00073,.00225,.00035],[high,pollen,honey,pollen],4)

func at(a,b,c,t):
 return a.lerp(b,t).lerp(b.lerp(c,t),t)

func stalk(p,q,tip,cut,colour,index):
 var joints=[]
 var radii=[]
 var shades=[]
 for k in 10:
  var f=k/9.
  joints.append(at(p,q,tip,f))
  radii.append(.0027-.00147*f)
  shades.append(low.lerp(high,.2+.549*f))
 twig(joints,radii,shades)
 var angle=rng.randf_range(.0,TAU)
 for j in range(1,7):
  angle+=2.317
  var d=Vector3(cos(angle),.0,sin(angle))
  var side=d.cross(UP)
  var y=UP.lerp(side,rng.randf_range(-.387,.34)).normalized()
  var length=rng.randf_range(.073,.174)*(1.-.073*j)
  organ(joints[j],d,y,length,length*rng.randf_range(.082,.173),rng.randf_range(-.119,.839),.061,low,high*rng.randf_range(.38,1.02))
 var toward=Vector3(rng.randf_range(-.8,.8),rng.randf_range(.32,.89),rng.randf_range(-.64,.75))
 if cut and index%2==0:toward.z=.952
 var size=rng.randf_range(.035,.067) if cut else rng.randf_range(.042,.08)
 bloom(tip,toward.normalized(),size,colour,rng.randf_range(.07,.61))
 # A second stem bends out of the leaf axil. Some of the tips are still furled.
 var branch=joints[5]
 var end=branch+Vector3(.095*cos(angle),rng.randf_range(.041,.137),.061*sin(angle))
 var a=branch.lerp(end,.44)+UP*.023
 twig([branch,a,end],[.0019,.00148,.00097],[low,high,high])
 var head=(end-a+UP*.034).normalized()
 if index%3==0:
  bloom(end,head,size*.779,colour,.51)
 else:
  twig([end,end+head*.023,end+head*.042],[.003,.01,.0004],[high,colour*.69,colour])

func cuttings():
 begin()
 var ivy=Color("e6dbc0").srgb_to_linear()
 var pearl=Color("fffae8").srgb_to_linear()
 for i in 8:
  var angle=i*2.4
  var tip=Vector3(cos(angle)*(.088+.024*i),.468-.039*i,.152*sin(angle))
  var p=VASE+UP*(HEIGHT-.034)+Vector3(.013*cos(angle),.0,.015*sin(angle))
  var q=p+tip*Vector3(.21,.69,.26)+Vector3(.0,.037,.0)
  stalk(p,q,p+tip,true,pearl if i%3 else ivy,i)
 # Lost petals lying against the foot, and one further along the ledge.
 for i in 6:
  var a=1.04+i*2.4+.21*sin(i*2.259)
  var d=Vector3(cos(a),.0,sin(a))
  var p=VASE+Vector3(cos(a)*(.136+.05*cos(i*4.317)),.001,.126*sin(a))
  if i==0:p+=Vector3(.281,.0,-.063)
  organ(p,d.rotated(UP,i*1.441),UP,.047-.004*(i%4),.014,.0,.12,ivy*.59,pearl*.82,true)
 finish()

func garden(side):
 begin()
 var p=Vector3(side*3.49,.488,-7.872)
 var colours=[Color("efdbc5"),Color("8c8cca"),Color("a8a2dc"),Color("f8edae")]
 for i in 15:
  var a=i*2.394+side
  var d=Vector3(.337*cos(a),.0,.222*sin(a))
  var root=p+d*.254
  var head=root+d*(.54+.027*i)+UP*rng.randf_range(.365,.871)
  var mid=root.lerp(head,.599)-d*.132+UP*rng.randf_range(-.066,.176)
  var tint=colours[(i*7+(1 if side>0 else 9))%4].srgb_to_linear()
  stalk(root,mid,head,false,tint,i)
 finish()

func arrange(room):
 r=room
 rng.seed=84019
 material=ShaderMaterial.new()
 material.shader=preload("res://starwort.gdshader")
 var shop=preload("res://armarium.gd").new()
 shop.r=r
 shop.basis=Basis.IDENTITY
 shop.anchor=Vector3.ZERO
 shop.brass=r.brass
 var glaze=ShaderMaterial.new()
 glaze.shader=preload("res://glaze.gdshader")
 glaze.set_shader_parameter("clay",preload("res://quarry.png"))
 shop.jar(VASE,HEIGHT,glaze)
 cuttings()
 garden(-1.)
 garden(1.)
