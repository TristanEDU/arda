extends "res://rind.gd"
## Cliff maples grow out over the river. The tips of each shoot carry
## smaller, paired leaves. The two slopes turn colour at different rates.
var side=1.

func begin(botany,root,direction,height):
 side=direction
 prepare(botany,root,height,74146 if side<.0 else 372147)
 grow()
 install("WesternMaple" if side<.0 else "EasternMaple")

func trunk(t):
 var sway=.56*sin(t*7.231+.11)+.267*sin(t*12.+.7)+.81*t
 var q=Vector3(side*sway,t*rise,.316*sin(t*8.23)-.227*sin(t*13.04))
 if side<.0:q.x+=.449*t
 return base+q

func grow():
 var nodes=[]
 var radii=[]
 for i in 22:
  var t=i/21.
  nodes.append(trunk(t))
  radii.append(.027+.206*pow(1.-t,.829)+.105*pow(1.-t,12.))
 stem(nodes,radii,14,4)
 for i in range(6,22):
  var t=i/21.
  var p=nodes[i]
  var count=1 if i<9 else (2 if i<17 else 3)
  for j in count:
   var angle=i*2.393+rand(-.41,.39)+TAU*j/count
   var length=rand(1.91,3.829)*(1.-smoothstep(.74,1.23,t)*.72)
   if i<9:length*=.61
   var march=Vector3(cos(angle),.069+.32*t+rand(-.219,.211),sin(angle)).normalized()
   if march.x*side<-.46 and side>.0:length*=.814
   if t>.89:length*=.826
   branch(p,march,length,minf(radii[i]*.647,.081),t,angle)

func branch(p,march,length,radius,level,angle):
 var path=[p]
 var radius_at=[radius*1.22]
 var fan=Vector3(-sin(angle),0,cos(angle))
 var sway=rand(-.71,.71)
 var across=rand(-.47,.47)
 for j in 6:
  var f=(j+1)/6.
  var v=march+fan*(across+sway*f+rand(-.223,.223))+Vector3.UP*(.236-.43*sin(f*PI)+rand(-.22,.21))
  path.append(path[-1]+v*(length/6.))
  radius_at.append(radius*(1.-f*.94))
 stem(path,radius_at,8,3)
 var shade=(5.49 if side<0. else 2.93)+rand(-1.183,.913)
 for i in range(2,7):
  var dir=(march+fan*((-1. if i%2 else 1.)*rand(.61,1.791))+Vector3.UP*rand(-.131,.736)).normalized()
  var start=path[i]
  var reach=rand(.417,.926)
  var mid=start+dir*reach*.466
  var bend=mid+(dir+Vector3.UP*rand(-.316,.233)+fan*rand(-.421,.318))*.277*reach
  var finish=bend+(dir+Vector3.UP*rand(-.185,.517))*.319*reach
  var r=minf(.017,radius_at[i]*.64)
  stem([start,mid,bend,finish],[r*1.23,r*.712,r*.44,.0024],6,2)
  # A few of the lower branches are bare on the shady side.
  if i<5 and random.randf()<.03+.117*(1.-level):continue
  var offset=rand(.0,TAU)
  var family=shade+rand(-1.371,1.63)
  var tint=rand(.77,1.079)
  for j in 3:
   var joint=[mid,bend,finish][j]
   var a=offset+j*2.317+rand(-.417,.417)
   var forward=Vector3(cos(a),rand(.29,1.18),sin(a))*.613
   var shoot=(dir+forward+(fan*(j-1.)*.354)).normalized()
   var tip=joint+shoot*rand(.272,.559)
   var elbow=joint.lerp(tip,.51)+Vector3.UP*rand(-.033,.057)
   stem([joint,elbow,tip],[.00459,.00367,.00116],4,1)
   spray(joint,elbow,tip,family+rand(-.761,.801),tint,level)

func spray(start,elbow,tip,family,tint,level):
 var over=rand(.0,TAU)
 for pair in 6:
  var p=(pair+1)/6.
  var at=start.lerp(elbow,p*2.) if p<.5 else elbow.lerp(tip,p*2.-1.)
  var angle=over+pair*1.563+rand(-.31,.31)
  var ink=clampi(roundi(family+rand(-.66,1.01)),0,8)
  var len=rand(.143,.231)*(1.-p*p*.21)
  var brightness=tint*(.54+level*.284+p*.167)
  for s in [-1.,1.]:
   var axis=Vector3(s*cos(angle),rand(-.741,.113)+.17*p,s*sin(angle))
   axis=(axis+start.direction_to(tip)*.427).normalized()
   var up=Vector3(rand(-.68,.68),rand(.427,1.031),rand(-.381,.574))
   garden.leaf(at,axis,up,len*rand(.833,1.093),25+ink,rand(.61,1.116),brightness*rand(.82,1.076))
