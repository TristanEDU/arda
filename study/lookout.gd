extends Control
# A second, temporary viewpoint over the same river. Never change the
# player's transform, even during entry or a focus change.
const Landing=preload("res://aqueduct.gd")
const LABEL=preload("res://Cinzel.ttf")
const HOT=Color("ffdf94")
const IVORY=Color("f9eed1")
const INK=Color("130f0c")
var eye=Camera3D.new()
var world
var pivot=Transform3D.IDENTITY
var points=[]
var centres=[]
var numbers=[]
var hems=[]
var choice=-1
var elapsed=.0
var span=.43
var phase=-1
var t=.0
var origin=Landing.OVERLOOK

var cloth
var lights
var posts=[]
var marks=[]
var old=-2

func line_of(room,mesh,shader):
 var patch=MultiMeshInstance3D.new()
 var group=MultiMesh.new()
 group.transform_format=MultiMesh.TRANSFORM_3D
 group.use_custom_data=true
 group.mesh=mesh
 group.instance_count=10
 patch.multimesh=group
 patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var ink=ShaderMaterial.new()
 ink.shader=shader
 if mesh is QuadMesh:ink.set_shader_parameter("cloth",preload("res://brocade.png"))
 patch.material_override=ink
 room.add_child(patch)
 return group

func raise_colours(r):
 var fabric=QuadMesh.new()
 fabric.size=Vector2.ONE
 fabric.subdivide_width=11
 fabric.subdivide_depth=8
 cloth=line_of(r,fabric,preload("res://pennon.gdshader"))
 lights=line_of(r,r.meshes.bead,preload("res://riverlamp.gdshader"))

func refresh():
 if !cloth:return
 var ledger=world.navigator
 old=choice
 for i in 10:
  var state=Color(1. if ledger.here==i else 0.,1. if ledger.houses[i]>0 else 0.,1. if choice==i else 0.,1. if ledger.urgent(i) else .0)
  lights.set_instance_custom_data(i,state)
  cloth.set_instance_custom_data(i,state)

func hang(r,index,p,front,roof):
 var ht=Landing.standard_height(index)
 var width=ht*.687
 var pole=Landing.crossbar(index)
 r.beam(roof,p-Vector3.UP*.597,p-Vector3.UP*.597-front*.46,.197)
 var forward=Vector3(origin.x-pole.x,0,origin.z-pole.z).normalized()
 var axis=Vector3.UP.cross(forward)
 var basis=Basis(axis,Vector3.UP,forward)
 r.beam(roof,p-Vector3.UP*2.157,pole,.151)
 r.beam(roof,pole-axis*width*.579,pole+axis*width*.579,.109)
 for side in [-1.,1.]:
  r.put(r.brass,pole+axis*width*.571*side,Vector3.ONE*.214,"bead")
 var form=basis*Basis.from_scale(Vector3(width,ht,width))
 cloth.set_instance_transform(index,Transform3D(form,pole-Vector3.UP*ht*.5))
 lights.set_instance_transform(index,Transform3D(Basis.from_scale(Vector3(.663,1.021,.663)),p))
 posts.append(pole-Vector3.UP*ht*.437)
 marks.append(pole-Vector3.UP*ht)

func install(r):
 world=r
 visible=false
 mouse_filter=MOUSE_FILTER_IGNORE
 r.add_child(self)
 eye.environment=r.cam.environment
 eye.near=.13
 r.add_child(eye)
 raise_colours(r)
 var roof=r.mat("5e4934","wood_table_001",.038,.45)
 for index in range(10):
  var u=(index+1.)/Landing.SPANS
  var facing=Landing.outward(u)
  var p=Landing.lantern(index)
  points.append(p)
  centres.append(Vector2.ZERO)
  numbers.append(Vector2.ZERO)
  hems.append(Vector2.ZERO)
  hang(r,index,p,facing,roof)
  for arr in [[-.6,.78,.179],[.514,.773,.09],[.629,.613,.122]]:
   r.put(roof,p+Vector3.UP*arr[0],Vector3(arr[1],arr[2],arr[1]),"rod")
  r.put(roof,p+Vector3.UP*.853,Vector3(.826,.553,.826),"cap6")
  r.put(r.brass,p+Vector3.UP*1.23,Vector3(.052,.61,.052),"rod")
  for j in 4:
   var a=j*PI/2.+.631
   r.put(roof,p+.351*Vector3(cos(a),0.,sin(a)),Vector3(.052,1.03,.052),"rod")

 refresh()

func trace(state):
 if OS.get_environment("WESTLANDS_LAB")=="1":print("WESTLANDS_RIVER ",state)

func leave():
 if !visible:return
 visible=false
 eye.clear_current(false)
 world.cam.make_current()
 world.idle_time=.0
 choice=-1
 refresh()
 trace("closed")

func begin():
 world.stop_flight()
 world.resume()
 world.focus=-1
 world.chosen=-1
 world.idle_time=.0
 world.status.hide()
 world.cursor.hide()
 world.hint.hide()
 for marker in world.marks:marker.hide()
 pivot=world.cam.get_camera_transform()
 eye.transform=pivot
 eye.fov=world.cam.fov
 visible=true
 elapsed=.0
 choice=clampi(world.navigator.here,0,9)
 phase=-1
 eye.make_current()
 if !world.smoke:world.effect(3)
 trace("opening")

func set_choice(i):
 if i<0 or i>=10:return
 if choice!=i:
  choice=i
  if !world.smoke and !world.sounds[3].playing:world.effect(3)
  announce()

func announce():
 if elapsed<span:return
 if old!=choice:refresh()
 var count=world.navigator.houses[choice]
 if phase!=choice:
  phase=choice
  trace(str(choice+1)+" "+str(count))

func inspect():
 if choice<0:return
 var target=choice
 leave()
 if world.desktop:world.open_leaf("inspect-"+str(target+1))

func visit():
 if choice<0:return
 var target=choice
 leave()
 if world.desktop and world.navigator.here!=target:world.open_leaf("settlement-"+str(target+1))

func hit(at):
 if elapsed<span:return -1
 var best=1.0
 var found=-1
 for i in points.size():
  var radius=maxf(16.,centres[i].distance_to(hems[i])*.257)
  var nearest=Geometry2D.get_closest_point_to_segment(at,centres[i],hems[i])
  var error=at.distance_to(nearest)/radius
  if error<best:found=i;best=error
 return found

func respond(event):
 if event is InputEventKey and event.pressed and !event.echo:
  match event.keycode:
   KEY_ESCAPE:leave()
   KEY_TAB,KEY_BACKTAB,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN:
    var previous=event.shift_pressed or event.keycode in [KEY_BACKTAB,KEY_LEFT,KEY_UP]
    set_choice(posmod(choice+(-1 if previous else 1),10))
   KEY_ENTER,KEY_KP_ENTER,KEY_E:visit()
   KEY_SPACE:inspect()
   KEY_0,KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9:
    set_choice(9 if event.keycode==KEY_0 else event.keycode-KEY_1)
   KEY_M:world.toggle_audio()
   KEY_R:leave();world.open_leaf("roads")
   KEY_W,KEY_A,KEY_S,KEY_D,KEY_SLASH,KEY_J,KEY_HOME,KEY_BACKSPACE,KEY_T,KEY_O,KEY_H:
    leave()
    return false
 elif event is InputEventMouseButton and event.pressed:
  match event.button_index:
   MOUSE_BUTTON_RIGHT:leave()
   MOUSE_BUTTON_WHEEL_UP:set_choice(posmod(choice-1,10))
   MOUSE_BUTTON_WHEEL_DOWN:set_choice(posmod(choice+1,10))
   MOUSE_BUTTON_LEFT:
    var target=hit(event.position)
    if target>=0:
     set_choice(target)
     if event.shift_pressed:inspect()
     else:visit()
 elif event is InputEventMouseMotion and elapsed>=span:
  set_choice(hit(event.position))
 return true

func tick(delta,view):
 if !visible:return false
 size=view
 t+=delta
 elapsed=minf(span,elapsed+delta)
 var u=smoothstep(.0,span,elapsed)
 var roof=Transform3D(Basis.from_euler(Vector3(.161,-.298,0.)),origin)
 eye.transform=pivot.interpolate_with(roof,u)
 var goal=rad_to_deg(2.*atan(.381*view.y/view.x))
 eye.fov=lerpf(world.cam.fov,goal,u)
 eye.force_update_transform()
 for i in points.size():
  var p=eye.unproject_position(points[i])
  centres[i]=p
  numbers[i]=eye.unproject_position(posts[i])
  hems[i]=eye.unproject_position(marks[i])
 announce()
 queue_redraw()
 return true

func letter(text,p,points_size,colour,display=true):
 var font=LABEL if display else ThemeDB.fallback_font
 var width=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,points_size).x
 var start=(p-Vector2(.5*width,-.34*points_size)).round()
 draw_string_outline(font,start,text,HORIZONTAL_ALIGNMENT_LEFT,-1,points_size,4,Color(INK,.86))
 draw_string(font,start,text,HORIZONTAL_ALIGNMENT_LEFT,-1,points_size,colour)

func _draw():
 if elapsed<span or choice<0:return
 var s=clampf(minf(size.x/1246.,size.y/757.),.82,1.596)
 var g=world.navigator
 # Continuous alpha across shared vertices avoids doubled dark seams.
 for j in 6:
  var from=j/6.
  var to=(j+1.)/6.
  var a=size.y*(1.-from*.296)
  var b=size.y*(1.-to*.296)
  var lower=Color(INK,.936*pow(1.-from,2.))
  var upper=Color(INK,.936*pow(1.-to,2.))
  draw_polygon(PackedVector2Array([Vector2(0,a),Vector2(size.x,a),Vector2(size.x,b),Vector2(0,b)]),PackedColorArray([lower,lower,upper,upper]))
 for i in centres.size():
  var selected=choice==i
  var active=i==g.here
  var colour=HOT if active or selected else (Color("a4e0dd") if g.houses[i]>0 else IVORY)
  var font_size=clampi(roundi(hems[i].distance_to(numbers[i])*.483),12,40)
  if g.urgent(i):letter("!",numbers[i]+Vector2(.0,font_size*1.09),font_size,Color("ffe587"),false)
  letter(str(i+1),numbers[i],font_size,colour,true)
  if selected:
   var point=centres[i]-Vector2(.0,27.*s+sin(t*3.28)*1.23)
   var w=4.68*s
   var diamond=PackedVector2Array([point-Vector2(0.,w*1.74),point+Vector2(w,.0),point+Vector2(.0,w*1.74),point-Vector2(w,.0)])
   draw_colored_polygon(diamond,HOT)
   diamond.append(diamond[0])
   draw_polyline(diamond,INK,1.26*s,true)
 var here=choice==g.here
 var count=g.houses[choice]
 var text=str(count)+(" window" if count==1 else " windows") if count>=0 else "Checking windows"
 if g.urgent(choice):text+="    ·    Agent needs attention"
 var centre=Vector2(size.x*.5,size.y-93.*s)
 var title=g.NAMES[choice]
 letter(title,centre,roundi(30*s),HOT)
 letter(("Here    ·    " if here else "")+text,centre+Vector2(.0,28.*s),roundi(17*s),IVORY,false)
 var phrase="Tab or 1–0   ·   Choose          Enter   ·   "+("Return" if here else "Travel")+"          Space   ·   Windows          R   ·   Map          Esc   ·   Leave"
 letter(phrase,centre+Vector2(.0,65.*s),roundi(14*s),IVORY,false)
