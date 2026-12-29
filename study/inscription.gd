extends Label

# A wash of ink, feathers and faded gilt below the letters. It has no
# input region and only redraws if the line changes width.
var wash=Control.new()
var previous=Vector2.ZERO
var previous_line=""

func _ready():
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 add_theme_constant_override("outline_size",3)
 add_theme_color_override("font_color",Color("fff0ca"))
 wash.mouse_filter=Control.MOUSE_FILTER_IGNORE
 wash.show_behind_parent=true
 add_child(wash)
 wash.draw.connect(illuminate)
 resized.connect(wash.queue_redraw)

func jewel(a,span,h,col):
 wash.draw_colored_polygon(PackedVector2Array([a+Vector2.LEFT*span,a+Vector2.UP*h,
   a+Vector2.RIGHT*span,a+Vector2.DOWN*h]),col)

func illuminate():
 if size.x<1.:return
 var edge=Color("dbb063")
 var mid=Color("fff1b9")
 var ink=Color("061212")
 var b=size.y*.5
 var s=clampf(size.y/28.,.735,1.32)
 var step=[-64.*s,-33.*s,-14.*s,size.x*.5,size.x+14.*s,size.x+33.*s,size.x+64.*s]
 var fade=[.0,.53,.77,.89,.77,.53,.0]
 var reach=[1.,b+1.*s,b+5.*s,b+6.*s,b+5.*s,b+1.*s,1.]
 for i in range(1,step.size()):
  var p=Vector2(step[i-1],b)
  var q=Vector2(step[i],b)
  var x=Vector2.UP*reach[i-1]
  var y=Vector2.UP*reach[i]
  var tint=Color(ink,fade[i-1])
  var other=Color(ink,fade[i])
  wash.draw_polygon(PackedVector2Array([p+x,q+y,q-y,p-x]),PackedColorArray([tint,other,other,tint]))
  for j in [-1.,1.]:
   var low=p+j*x
   var high=q+j*y
   var fray=Vector2(.0,-3.*s*j)
   wash.draw_polygon(PackedVector2Array([low,high,high+fray,low+fray]),
    PackedColorArray([tint,other,Color(ink,.0),Color(ink,.0)]))
   wash.draw_line(low,high,Color(edge,.44*minf(fade[i],fade[i-1])),.875*s,true)
 for direction in [-1.,1.]:
  var from=Vector2(size.x if direction>0. else 0.,b)
  var axis=Vector2(direction*s,.0)
  var a=from+axis*23.
  wash.draw_line(from+axis*11.,from+axis*51.,Color(ink,.72),2.84*s,true)
  wash.draw_line(from+axis*11.,from+axis*48.,Color(edge,.71),1.*s,true)
  jewel(a,9.*s,6.5*s,Color("231c17"))
  jewel(a,8.*s,5.5*s,edge)
  jewel(a,5.6*s,3.8*s,Color("183736"))
  jewel(a,2.4*s,2.6*s,mid)
  jewel(from+axis*43.,4.4*s,1.84*s,edge)

func arrange(line,frame,aim=Vector2(-10000.,-10000.)):
 if previous_line!=line or previous!=frame:
  previous_line=line
  previous=frame
  text=line
  var pixels=clampi(roundi(frame.y/49.),17,27)
  add_theme_font_size_override("font_size",pixels)
  reset_size()
  if size.x>frame.x-132.:
   pixels=maxi(13,floori(pixels*(frame.x-132.)/size.x))
   add_theme_font_size_override("font_size",pixels)
   reset_size()
  scale=Vector2.ONE*minf(1.,(frame.x-125.)/maxf(1.,size.x))
 var actual=size*scale
 var y=frame.y-actual.y-maxf(27.,frame.y*.038)
 if absf(aim.x-frame.x*.5)<actual.x*.5+56. and aim.y>y-maxf(48.,frame.y*.068):
  y=minf(y,aim.y-maxf(88.,frame.y*.141))
 position=Vector2((frame.x-actual.x)*.5,y).round()
