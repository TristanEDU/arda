extends RefCounted
# Ten lanterns above the eastern road. A lamp and the corresponding
# pin on the map use the very same material so they always agree.
const EYE=Vector3(5.789,5.045,1.62)
# Bearing, distance in metres, height of the lantern, stonework.
const TOWERS=[
 [-.976,39.2,9.66,2],[-.746,28.3,4.36,0],[-.561,50.4,10.15,1],
 [-.33,33.42,2.951,0],[-.118,45.64,8.48,3],[.098,29.34,5.49,2],
 [.316,48.128,10.31,0],[.532,34.47,5.83,1],[.771,62.78,12.65,3],
 [.991,38.82,7.13,1]]
var ridge=FastNoiseLite.new()
var rng=RandomNumberGenerator.new()
var lamps=[]
var lights=[]
var b
var r
var granite
var chalk
var russet
var tile
var pine
var boughs
var radiance=[]
var skirts=SurfaceTool.new()

const HUES=[
 ["b39972","dcc297","468475","eda958","397958"],
 ["a67b59","d8b785","a74d32","de9a4a","853b1b"],
 ["c8c6b5","f5e7c1","287d84","efbd65","46abae"],
 ["80796b","b3a484","544a40","dd9348","ab501c"],
 ["c1b488","ffdda6","a1813f","f4c465","82a861"],
 ["ba9471","f7ce84","916337","efaf4a","6c963d"],
 ["c2c5cf","f6eee0","395372","d9b37d","658ad1"],
 ["ada597","decdac","877e72","c7a371","7f847a"],
 ["535252","6c6659","3d3938","be682c","802e1d"],
 ["adc3c4","f3ead0","398d97","cec2af","357a9f"]]
var surfaces=[]
var detailed=false
var mountain
var tree_line
var built_road=false

func divide():
 if "--plain-hills" in OS.get_cmdline_user_args():return
 var body=ShaderMaterial.new()
 body.shader=preload("res://divide.gdshader")
 body.set_shader_parameter("faults",preload("res://mossy_rock_normal.jpg"))
 body.set_shader_parameter("vein",preload("res://medieval_blocks_03.jpg"))
 body.set_shader_parameter("schist",preload("res://mossy_rock.jpg"))
 body.set_shader_parameter("broken",preload("res://rusty_iron_02_diff_1k.jpg"))
 var ridge_line=Node3D.new()
 for level in 3:
  var name="res://divide%d.oak"%level
  if !preload("res://carven.gd").new().build(ridge_line,name,body) or ridge_line.get_child_count()!=7*(level+1):
   ridge_line.free()
   return
 for node in ridge_line.get_children():
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  node.layers=8
 r.finish.set_shader_parameter("eastern_range",true)
 mountain=body
 surfaces.append(mountain)
 r.add_child(ridge_line)
 print("Raised three ridges")
 var needles=ShaderMaterial.new()
 needles.shader=preload("res://glen.gdshader")
 needles.set_shader_parameter("canopy",preload("res://larch.png"))
 var glen=Node3D.new()
 if !preload("res://carven.gd").new().build(glen,"res://glen.oak",needles) or glen.get_child_count()!=7:
  glen.free()
  return
 for node in glen.get_children():
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  node.layers=8
 tree_line=needles
 surfaces.append(needles)
 r.add_child(glen)
 print("Planted the valley")

func sightlines():
 if "--plain-towers" in OS.get_cmdline_user_args():return false
 var stone=ShaderMaterial.new()
 stone.shader=preload("res://belfry.gdshader")
 stone.set_shader_parameter("stone",preload("res://medieval_blocks_03.jpg"))
 stone.set_shader_parameter("worn",preload("res://brown_leather.jpg"))
 stone.set_shader_parameter("grain",preload("res://wood_table_001.jpg"))
 stone.set_shader_parameter("fleck",preload("res://rusty_iron_02_diff_1k.jpg"))
 stone.set_shader_parameter("valley",preload("res://high-pass.png"))
 stone.set_shader_parameter("joints",preload("res://medieval_blocks_03_normal.jpg"))
 stone.set_shader_parameter("pitted",preload("res://rusty_iron_02_nor_gl_1k.jpg"))
 # Assemble outside the scene. Keep the plain silhouettes as a single
 # fallback if even one of the pairs is absent or incomplete.
 var batch=Node3D.new()
 for pair in 5:
  var name="res://watches%d.oak"%pair
  if !preload("res://carven.gd").new().build(batch,name,stone) or batch.get_child_count()!=2*(pair+1):
   batch.free()
   return false
 for index in 10:
  var node=batch.get_child(index)
  var mat=stone.duplicate()
  for k in 5:
   mat.set_shader_parameter(["body","dress","slates","alloys","shade"][k],Color(HUES[index][k]))
  var row=TOWERS[index]
  var pos=EYE+direction(row[0])*row[1]
  pos.y=row[2]
  mat.set_shader_parameter("axis",pos)
  mat.set_shader_parameter("lamp",Color("000000"))
  node.material_override=mat
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  node.layers=8
  surfaces.append(mat)
 r.add_child(batch)
 print("Raised ten watchtowers")
 if "--plain-bridges" not in OS.get_cmdline_user_args():
  var arcades=Node3D.new()
  if preload("res://carven.gd").new().build(arcades,"res://causeway.oak",stone) and arcades.get_child_count()==10:
   for i in 10:
    var section=arcades.get_child(i)
    var finish=surfaces[i].duplicate()
    finish.set_shader_parameter("lamp",Color("000000"))
    section.material_override=finish
    section.layers=8
    section.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    surfaces.append(finish)
   built_road=true
   r.add_child(arcades)
   print("Laid the hill road")
  else:arcades.free()
 return true

func climate(sun,dusk,ray,wet):
 if boughs:
  boughs.set_shader_parameter("gust",.56+r.air.air_mass.gust*2.4)
  boughs.set_shader_parameter("wet",wet)
  boughs.set_shader_parameter("sun",sun)
  boughs.set_shader_parameter("cloud",r.air.air_mass.cloud)
  boughs.set_shader_parameter("toward_sun",r.finish.get_shader_parameter("toward_sun"))
 if surfaces.is_empty():return
 for hillside in [mountain,tree_line]:
  if !hillside:continue
  hillside.set_shader_parameter("cloud",r.air.air_mass.cloud)
  hillside.set_shader_parameter("veils",r.air.air_mass.veil)
  hillside.set_shader_parameter("toward_sun",r.finish.get_shader_parameter("toward_sun"))
 var morning=r.finish.get_shader_parameter("morning_weights")
 var evening=r.finish.get_shader_parameter("evening_weights")
 for m in surfaces:
  m.set_shader_parameter("morning",morning)
  m.set_shader_parameter("evening",evening)
  m.set_shader_parameter("sun",sun)
  m.set_shader_parameter("low",dusk)
  m.set_shader_parameter("ray",ray)
  m.set_shader_parameter("wet",wet)

func direction(phi):
 return Vector3(cos(phi),0,sin(phi))

func grade(point):
 var cross=Vector2(point.x-EYE.x,point.z-EYE.z)
 var depth=cross.length()
 var n=ridge.get_noise_2dv(cross)
 var crag=ridge.get_noise_2dv(cross*3.5+Vector2(10.,-18.))
 var ledge=-12.67+minf(62.,depth)*.244+sin(cross.angle()*5.61)*1.27
 return ledge+4.14*n+.997*crag-5.8*(1.-smoothstep(10.,25.,depth))

func terrain(phi,depth):
 var p=EYE+direction(phi)*depth
 p.y=grade(p)
 return p

func shoulders():
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var n=179
 for i in n:
  var phi=-1.137+2.478*float(i)/(n-1.)
  for j in 79:
   var dist=10.9+j*.952
   var p=terrain(phi,dist)
   var moss=smoothstep(.063,.83,ridge.get_noise_2d(p.x,p.z)+.29)
   st.set_color(Color("ced2d0").lerp(Color("678247"),moss))
   st.set_uv(Vector2(p.x,p.z))
   st.add_vertex(p)
   if i!=0 and j!=0:
    var base=i*79+j
    for k in [0,-1,-79,-79,-1,-80]:st.add_index(base+k)
 st.generate_normals()
 st.generate_tangents()
 var bank=MeshInstance3D.new()
 bank.mesh=st.commit()
 bank.material_override=granite
 bank.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 r.add_child(bank)
 for j in (810 if r.cinema else 469):
  var phi=rng.randf_range(-1.107,1.288)
  var dist=rng.randf_range(14.,83.)
  var wood=rng.randf_range(2.03,6.44)
  var p=terrain(phi,dist)
  if dist>53.:wood*=1.66
  if dist<43.:wood*=.823
  pine.tree(p-Vector3.UP*.523,wood)

func ring(m,p,width,height):
 b.piece(m,p,Vector3(width,height,width),.0,.0,"turned")

func cap(m,top,radius,rise):
 # A single curved skin laid over close-set rafters. Keep the surface
 # continuous when seen through the glass at its highest magnification.
 var tint=m.albedo_color
 var seam=24
 var slices=12
 for i in range(seam):
  for j in range(slices):
   var dy=float(j)/slices
   var a=TAU*i/seam
   var root=Vector3.ZERO
   for v in [0,1,2,2,3,0]:
    var theta=a+TAU/seam*float(v==1 or v==2)
    var axis=direction(theta)
    var bend=dy+float(v>=2)/slices
    var scale=.021+pow(1.-bend,1.614)
    var flare=1.+.017*cos(theta*12.)*(1.-bend)
    var point=top+axis*radius*scale*flare+Vector3.UP*(bend*rise+.043*cos(theta*6.)*pow(1.-bend,3.))
    var normal=(axis+Vector3.UP*1.614*pow(1.-bend,.614)*radius/rise).normalized()
    skirts.set_normal(normal)
    skirts.set_uv(Vector2(theta/TAU,bend))
    var light=.837+.073*cos(i*3.17)+.081*pow(bend,.33)
    skirts.set_color(Color(tint.r*light,tint.g*light,tint.b*light))
    skirts.add_vertex(point)
    if v==0:root=point
    if v==3 and i%2==0:b.beam(b.bronze if i%4 else b.gold,root,point,.031)
  if i%4==0:
   var eave=top+direction(TAU*i/seam)*radius*1.047
   ring(b.gold,eave+Vector3.UP*.064,.072,.37)
   ring(b.gold,eave+Vector3.UP*.244,.116,.088)
 ring(b.tar,top,radius*2.041,.091)
 ring(b.gold,top-Vector3.UP*.019,radius*2.06,.033)
 var crest=top+Vector3.UP*rise
 ring(b.gold,crest+Vector3.UP*.17,.074,1.083)
 ring(b.gold,crest+Vector3.UP*.696,.127,.107)
 ring(b.gold,crest,.187,.164)
 b.piece(b.gold,crest+Vector3.UP*.45,Vector3(.237,.361,.237),.0,.0,"orb")
 var bob=crest+Vector3.UP*.979
 for s in [-1.,1.]:
  var outer=bob+Vector3.BACK*(.107*s)
  b.beam(b.gold,bob-Vector3.UP*.264,outer,.043)
  b.beam(b.gold,outer,bob+Vector3.UP*.172,.034)

func seat_lights(index,here,occupied,urgent=false):
 var lamp=radiance[index]
 lamp.light_color=Color("ff642c" if urgent else "ffb04f" if here else "58dedd")
 lamp.light_energy=5.34 if urgent else 4.1 if here else (2.38 if occupied else .0)
 lamp.visible=urgent or here or occupied
 if detailed:
  # The signal that lights this lens also drives the actual desk pin.
  surfaces[index].set_shader_parameter("lamp",lamps[index].emission)
  surfaces[index].set_shader_parameter("wick",lamps[index].emission_energy_multiplier)

func simple_tower(index,centre,kind):
 var roof=[b.roofs[3],b.roofs[0],russet,tile][kind]
 var radius=[1.045,1.296,1.169,1.44][kind]
 var rise=[3.91,2.72,2.39,4.25][kind]
 var length=maxf(8.,centre.y-grade(centre)+4.)
 var tower=centre-Vector3.UP*1.199
 ring(b.ashlar,tower-Vector3.UP*(length*.5),1.587*radius,length)
 for rim in [[-6.157,1.78,.193],[-4.932,1.712,.083],[-2.306,1.782,.208],[-1.853,1.769,.086],[-1.426,1.891,.229],[-1.239,2.165,.192],[-1.109,2.21,.091],[1.143,2.076,.114],[1.349,2.256,.248],[1.534,2.429,.132]]:
  ring(b.gold if rim[2]<.097 else chalk,centre+Vector3.UP*rim[0],radius*rim[1],rim[2])
 for i in range(10):
  var theta=.62831853*(i+.5)+TOWERS[index][0]
  var a=direction(theta)
  var tangent=direction(theta+PI*.5)
  var edge=centre+a*radius*.882
  var mid=centre+direction(theta+.31416)*radius*.903+Vector3.UP*1.096
  ring(chalk,edge,.118 if kind!=3 else .173,2.251)
  for dy in [-.981,.584,.737]:ring(chalk,edge+Vector3.UP*dy,.183,.115)
  b.beam(chalk,edge+Vector3.UP*.514,mid,.097)
  b.beam(chalk,centre+direction(theta+.62832)*radius*.882+Vector3.UP*.514,mid,.097)
  b.beam(chalk,edge-Vector3.UP*1.421,edge-Vector3.UP*2.371-a*.291,.155)
  for e in [-3.443,-5.623,-7.39]:
   var jamb=centre+a*radius*.796+Vector3.UP*e
   b.piece(b.windows if rng.randf()<.238 else b.shadow,jamb,Vector3(.241,.937,.134),PI*.5-theta)
   b.piece(chalk,jamb-Vector3.UP*.49,Vector3(.432,.094,.244),PI*.5-theta)
   for s in [-1.,1.]:b.beam(chalk,jamb+Vector3.UP*.461+tangent*.128*s,jamb+Vector3.UP*.661,.064)
  if i%2==1 and kind!=2:
   var tip=centre+a*radius*1.06+Vector3.UP*1.75
   ring(chalk,tip,.224,.82)
   b.piece(roof,tip+Vector3.UP*.614,Vector3(.346,.69,.346),0.,.0,"cap8")
   ring(b.gold,tip+Vector3.UP*1.045,.027,.254)
 cap(roof,centre+Vector3.UP*1.586,radius*1.265,rise)
func lantern(index,centre,kind):
 if !detailed:simple_tower(index,centre,kind)
 var shared=r.mat("896135","",.05,.36).duplicate()
 shared.roughness=.253
 lamps.append(shared)
 lights.append(centre)
 var spill=OmniLight3D.new()
 spill.position=centre
 spill.omni_range=3.837
 spill.light_cull_mask=8
 spill.visible=false
 radiance.append(spill)
 r.add_child(spill)
 var crystal=MeshInstance3D.new()
 crystal.mesh=r.meshes.bead
 crystal.material_override=shared
 crystal.position=centre
 crystal.scale=Vector3(.273,.725,.273) if detailed else Vector3(.812,1.442,.812)
 crystal.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 r.add_child(crystal)
 if detailed:
  for i in 30:rng.randf()
  return
 for s in [-1.,1.]:
  ring(b.gold,centre+Vector3.UP*s*.648,.369,.126)
  ring(b.bronze,centre+Vector3.UP*s*.846,.118,.562)
 ring(b.gold,centre,.862,.036)

func viaduct(left,right):
 var a=left
 var c=right
 var h=minf(a.y,c.y)-4.607
 a.y=h
 c.y=h
 var length=a.distance_to(c)
 var tangent=a.direction_to(c)
 var angle=atan2(-tangent.z,tangent.x)
 var n=ceili(length/5.129)
 var center=a.lerp(c,.5)
 for spec in [[.468,.098,1.231,b.gold],[.02,.144,1.442,chalk],[-.252,.391,1.192,b.ashlar]]:
  b.piece(spec[3],center+Vector3.UP*spec[0],Vector3(length,spec[1],spec[2]),angle)
 for i in range(n+1):
  var axis=a.lerp(c,i/float(n))
  b.piece(b.ashlar,axis-Vector3.UP*8.24,Vector3(.592,16.25,1.437),angle)
  b.piece(chalk,axis-Vector3.UP*2.373,Vector3(.924,.29,1.787),angle)
  b.piece(chalk,axis+Vector3.UP*.331,Vector3(.17,.72,1.231),angle)
  if i>=n:break
  for s in [-1.,1.]:
   var edge=axis+Vector3(-tangent.z,0,tangent.x)*s*.576
   var last=edge-Vector3.UP*2.389
   for j in range(1,10):
    var theta=PI*j/9.
    var p=edge+tangent*(length/n*.5*(1.-cos(theta)))-Vector3.UP*(2.389-1.972*sin(theta))
    b.beam(chalk,last.lerp(p,-.059),p.lerp(last,-.059),.243)
    last=p

func raise_towers(builder):
 b=builder
 r=b.room
 rng.seed=4509
 ridge.seed=1717
 ridge.frequency=.116
 ridge.fractal_octaves=4
 granite=r.mat("b0bdb8","mossy_rock").duplicate()
 granite.vertex_color_use_as_albedo=true
 granite.cull_mode=BaseMaterial3D.CULL_DISABLED
 granite.uv1_scale=Vector3.ONE*.12
 granite.normal_scale=1.34
 chalk=r.mat("e6d9bd","medieval_blocks_03",.043)
 russet=r.mat("b6795b","wood_table_001",.029)
 tile=r.mat("455c71","brown_leather",.05)
 pine=preload("res://evergreen.gd").new() if "--plain-firs" in OS.get_cmdline_user_args() else preload("res://spruces.gd").new()
 if "--plain-firs" in OS.get_cmdline_user_args():pine.material=r.air.breeze
 else:
  boughs=ShaderMaterial.new()
  boughs.shader=preload("res://needle.gdshader")
  boughs.set_shader_parameter("spruce",preload("res://spruce.png"))
  boughs.set_shader_parameter("canopy",preload("res://larch.png"))
  pine.material=boughs
 shoulders()
 detailed=sightlines()
 divide()
 skirts.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in TOWERS.size():
  var row=TOWERS[i]
  var pos=EYE+direction(row[0])*row[1]
  pos.y=row[2]
  lantern(i,pos,row[3])
  if i and !built_road:viaduct(lights[i-1],pos)
  var wing=pos+direction(row[0])*(4.2+float(i%3)*1.719)
  wing.y=pos.y-5.919-(1.713 if i%2 else .0)
  var angle=-PI*.5-row[0]+rng.randf_range(-.311,.177)
  if !built_road:b.house(wing,4 if i%3==1 else 3,.819,angle)
  for j in 19:
   var a=rng.randf_range(.0,TAU)
   var p=pos+direction(a)*rng.randf_range(2.,5.973)
   p.y=grade(p)-.381
   pine.tree(p,rng.randf_range(2.3,7.4))
 if !detailed:
  skirts.index()
  skirts.generate_tangents()
  var tiles=MeshInstance3D.new()
  tiles.mesh=skirts.commit()
  var glaze=r.mat("ffffff","brown_leather",.012).duplicate()
  glaze.albedo_texture=preload("res://stone_tiles.jpg")
  glaze.vertex_color_use_as_albedo=true
  glaze.vertex_color_is_srgb=true
  glaze.albedo_color=Color(1.26,1.45,1.76)
  glaze.cull_mode=BaseMaterial3D.CULL_DISABLED
  glaze.uv1_scale=Vector3.ONE*.36
  glaze.roughness=.383
  tiles.material_override=glaze
  tiles.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  r.add_child(tiles)
 skirts=null
 pine.finish(r)
 b=null
 pine=null
