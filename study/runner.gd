extends "res://rind.gd"
## Ivy climbs the outside of the parapet, creeps along the coping,
## then bends towards the terrace. Every petiole returns to the vine.
func train(botany):
 prepare(botany,Vector3(.0,.111,-8.41),1.1,714432)
 for cut in [
  [-3.896,.32,.48],[-3.617,.66,.73],[-3.241,-.13,.33],
  [-2.943,.805,.446],[-2.946,.39,.65],[-2.653,.609,.277],
  [-2.349,.842,.461],[-1.759,-.301,.518],[-1.712,.857,.89],
  [-1.319,.293,.747],[-1.343,-.283,.425],[-1.039,.523,.23],
  [.791,.417,.43],[.848,.668,.67],[.983,-.23,.31],
  [1.24,.596,.418],[1.799,-.541,.816],[1.743,.281,.648],
  [2.122,.83,.41],[2.444,.391,.313],[2.731,-.631,.61],
  [2.94,.365,.913],[3.301,-.461,.743],[3.618,.176,.499]]:
  creep(cut[0],cut[1],cut[2])
 install("Ivy",true)

func creep(x,reach,drop):
 var stem_path=[]
 var width=[]
 var seed_angle=rand(.0,TAU)
 var wave=rand(.021,.056)
 var inside=rand(.0,.134)
 var up=rand(.015,.084)
 var pigment=random.randi_range(0,3)
 for j in 28:
  var f=j/27.
  var on_top=smoothstep(.031,.297,f)
  var hang=smoothstep(.59,1.13,f)
  var z=-8.527+.379*smoothstep(.26,.705,f)+hang*inside
  var y=.761+.341*on_top+up*sin(PI*f)-drop*hang
  if !j:z=-8.394
  var u=x+reach*(f-.158)+wave*sin(11.*f+seed_angle)
  var node=Vector3(u,y,z)
  stem_path.append(node)
  width.append(.0071-.0057*f)
  if j<3 or (j<7 and j%2==0):continue
  var dir=1. if j%2 else -1.
  var axis=Vector3(dir*rand(.263,.96),rand(-.711,.41),rand(.247,.91))
  var face=Vector3(rand(-.411,.681),rand(.116,.511),1.)
  if f<.649:
   axis.y=rand(-.26,.49)
   if f<.31:axis.z=rand(-.68,-.23)
   face=Vector3(rand(-.413,.442),1.,rand(.192,.663))
  else:axis.y-=.47
  axis=axis.normalized()
  var elbow=node+axis*.016+face*rand(.006,.028)
  var root=elbow+axis*rand(.016,.042)+face*rand(.003,.014)
  var kind=clampi(pigment+random.randi_range(-1,1),0,5)
  var size=rand(.104,.178)*(.98-.368*smoothstep(.64,1.,f))
  var value=rand(.711,1.194)
  if f>.637:value*=.841
  stem([node,elbow,root],[.00206,.001412,.001173],5,2)
  garden.leaf(root,axis,face,size,kind,.459,value)
  if j%7==2:
   var fork=Vector3(-axis.x,axis.y*.611,axis.z)
   var tip=node+fork*rand(.041,.073)+face*.021
   stem([node,tip],[.00151,.001098],5,1)
   garden.leaf(tip,fork,face,size*.74,kind,.578,value*.873)
 stem(stem_path,width,8,2)
