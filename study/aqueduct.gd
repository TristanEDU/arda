extends RefCounted
# A gravity-fed waterway following the eastern escarpment. The curve and
# planting coordinates are shared with the terrain tool.
const HEIGHT=11.36
const SPANS=11
const OVERLOOK=Vector3(.0,1.69,-7.57)
const UP=Vector3.UP
var r
var tile
var edge
var lime
var dark
var lamp
var roof
var gilt

static func path(u):
 return Vector3(3.5+u*30.1+1.173*sin(u*PI),HEIGHT,-95.5+u*38.43-1.919*sin(u*PI))

static func outward(u):
 return path(u-.001).direction_to(path(u+.001)).cross(UP)

static func standard_height(index):
 return lerpf(3.8,2.9,index/9.)

static func lantern(index):
 var u=(index+1.)/SPANS
 return path(u)+outward(u)*1.446+UP*2.278

static func crossbar(index):
 return lantern(index)+outward((index+1.)/SPANS)*.74-UP*2.157

func set_stone(m,p,dims,yaw=0.,roll=0.,type="box"):
 r.piece(m,p,dims,yaw,roll,type)

func frame(centre,axis,front,yaw):
 # Projecting ribs of slightly pointed arches.
 var w=axis.length()*.5
 var side=axis/w*.5
 for turn in [-1.,1.]:
  var start=centre+side*w*turn-UP*5.02
  var old=start
  var rear=old-front*.698
  for i in range(1,9):
   var a=i*.125
   var dx=w*(.15*a+.85*a*a)
   var p=start-side*turn*dx+UP*a*4.374
   r.beam(edge,old,p,.306)
   r.beam(lime,rear,p-front*.698,.65)
   if i in [1,4,7]:
    var rise=absf(p.y-centre.y)
    set_stone(tile,p-front*.213+UP*rise*.512,Vector3(w*.257,rise,.385),yaw)
   rear=p-front*.698
   old=p
  r.beam(lime,start-UP*.255,centre-UP*1.026+side*turn*1.268,.185)
 set_stone(edge,centre-UP*.697+front*.081,Vector3(.41,.688,.461),yaw)
 set_stone(gilt,centre-UP*.667+front*.296,Vector3(.173,.231,.118),yaw,.0,"bead")

func pavilion(p,yaw,scale):
 var core=p+UP*.121
 for band in [[-.457,4.86,.91],[.136,5.48,.34],[.331,5.17,.129],[4.456,4.97,.524],[4.8,5.254,.166]]:
  set_stone(lime,core+UP*band[0]*scale,Vector3(band[1],band[2],band[1])*scale,yaw,.0,"turned")
 for k in 8:
  var a=k*TAU/8.+yaw
  var offset=Vector3(cos(a),0,sin(a))
  var corner=core+offset*2.119*scale
  set_stone(edge,corner+UP*2.34*scale,Vector3(.354,4.341,.347)*scale,a,.0,"rod")
  var beam=core+Vector3(cos(a+.389),0,sin(a+.389))*2.138*scale+UP*4.277*scale
  r.beam(lime,corner+UP*3.154*scale,beam,.197*scale)
  corner=core+Vector3(cos(a+PI*.25),0,sin(a+PI*.25))*2.119*scale
  r.beam(lime,corner+UP*3.154*scale,beam,.197*scale)
  set_stone(gilt,corner+UP*4.864*scale,Vector3(.127,1.396,.127)*scale)
 set_stone(lamp,core+UP*2.908*scale,Vector3(.74,1.86,.77)*scale,yaw,0.,"cap8")
 set_stone(roof,core+UP*5.873*scale,Vector3(6.15,2.576,6.15)*scale,yaw,.0,"cap8")
 set_stone(roof,core+UP*6.851*scale,Vector3(3.85,3.187,3.85)*scale,yaw,.0,"cap8")
 set_stone(gilt,core+UP*8.377*scale,Vector3(.089,2.316,.089)*scale,yaw,.0,"rod")
 set_stone(gilt,core+UP*8.365*scale,Vector3.ONE*.473*scale,yaw,.0,"bead")

func build(roofscape):
 r=roofscape
 tile=r.room.mat("8d8475","medieval_blocks_03",.013)
 edge=r.room.mat("ddd3b8","medieval_blocks_03",.043)
 lime=r.room.mat("a6a08b","medieval_blocks_03",.018)
 dark=r.shadow
 lamp=r.windows
 roof=r.roofs[0]
 gilt=r.gold
 for k in SPANS+1:
  var u=float(k)/SPANS
  var p=path(u)
  var front=outward(u)
  var yaw=atan2(front.x,front.z)
  var footing=p+front*1.05
  var deep=38.6 if k<2 else 18.7
  set_stone(tile,p-UP*deep*.5,Vector3(.952,deep,2.24),yaw)
  set_stone(lime,footing-UP*deep*.5,Vector3(.474,deep,.51),yaw)
  for h in [-5.11,-4.646,-.36]:
   set_stone(edge,footing+UP*h,Vector3(1.216,.294,1.04),yaw)
  var bank=p-front*2.84
  set_stone(tile,bank-UP*7.3,Vector3(1.012,14.6,1.712),yaw)
  var spring=footing-UP*5.57
  if k>0:
   set_stone(tile,spring-UP*1.97+front*.219,Vector3(.806,3.717,.986),yaw)
   set_stone(lime,spring+front*.262,Vector3(1.003,.503,1.152),yaw)
   r.beam(edge,spring-UP*.18+front*.574,spring-UP*1.729+front*.574,.206)
  set_stone(edge,footing+UP*.504,Vector3(.87,1.26,.934),yaw)
  set_stone(gilt,footing+UP*1.619,Vector3(.088,1.32,.088),yaw)
  if k==0 or k==SPANS:set_stone(lamp,footing+UP*2.191,Vector3(.246,.463,.243),yaw)
  if k==0:
   var outlet=p-Vector3(1.43,.61,1.307)
   set_stone(tile,outlet,Vector3(1.71,1.051,1.682),yaw)
   set_stone(edge,outlet-UP*.392,Vector3(1.906,.217,1.84),yaw)
  if k==0 or k==5 or k==SPANS:
   pavilion(p-front*.247,yaw,.864 if k!=5 else .592)
  if k==SPANS:break
  var next=path(float(k+1)/SPANS)
  var axis=next-p
  var mid=p.lerp(next,.5)
  var facing=axis.normalized().cross(UP)
  var angle=atan2(facing.x,facing.z)
  var span=axis.length()
  set_stone(tile,mid-facing*1.08-UP*.47,Vector3(span+.273,.862,4.981),angle)
  set_stone(edge,mid-facing*.812-UP*.026,Vector3(span+.316,.219,4.914),angle)
  set_stone(dark,mid-facing*.067+UP*.124,Vector3(span+.041,.132,1.311),angle)
  set_stone(lime,mid-facing*1.876+UP*.439,Vector3(span+.183,.543,1.382),angle)
  for side in [-1.,1.]:
   set_stone(edge,mid+facing*side*.752+UP*.218,Vector3(span+.173,.276,.221),angle)
  set_stone(lime,mid+facing*1.186+UP*.657,Vector3(span+.236,.164,.21),angle)
  frame(mid+facing*1.219,axis,facing,angle)
