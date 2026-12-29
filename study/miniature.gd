extends RefCounted
# Offline cutaway for the architect's tray. Load only in a disposable
# --test --gallery process. Local shader resources are clipped in place.
# Each plate uses the same orthographic camera so the stair aligns exactly.
func plinth(r,top):
 # Pearl line between turned walnut steps. Keep the tool marks the size of
 # the miniature. The balcony projects over the front of the base.
 var wood=r.mat("b78059","wood_table_001",.052)
 wood.uv1_scale=Vector3.ONE*1.316
 var polished=r.mat("663723","wood_table_001",.02)
 var bead=r.mat("bc793b","",.085,.43)
 var edge=r.mat("efbc6c","",.16,.51)
 var inset=r.mat("3b2119","",.026)
 var stars=r.mat("a0d4c0","",.14,.36)
 for step in [[-.405,.084,.19,polished],[-.34,.046,.196,edge],[-.272,.105,.163,wood],
              [-.194,.05,.094,inset],[-.144,.049,.114,bead],[-.083,.084,.02,wood]]:
  var plus=step[2]
  var middle=step[0]
  var thickness=step[1]
  r.put(step[3],Vector3(.0,middle,.045),Vector3(11.496+2*plus,thickness,11.414+2*plus))
  r.put(step[3],Vector3(0,middle-.001,-7.064-plus*.5),Vector3(8.27+2*plus,thickness,2.85+plus))
 for side in [-1,1]:
  # The vertical wall edge is hidden by a bead, as on a real cut model.
  for z in [5.685,-5.52]:
   r.put(polished,Vector3(side*5.67,top*.5,z),Vector3(.251,top+.1,.245))
   r.put(bead,Vector3(side*5.767,top*.5,z),Vector3(.117,top+.1,.117),"rod")
   r.put(wood,Vector3(side*5.62,top+.04,z),Vector3(.44,.195,.44))
   r.put(edge,Vector3(side*5.62,top+.129,z),Vector3(.28,.067,.28),"rod")
   r.put(inset,Vector3(side*5.62,top+.168,z),Vector3(.236,.053,.236),"rod")
   r.put(stars,Vector3(side*5.62,top+.184,z),Vector3(.142,.124,.142),"orb")
  for z in [-5.61,-8.43]:
   r.put(inset,Vector3(side*4.102,.418,z),Vector3(.173,.953,.173))
   r.put(edge,Vector3(side*4.102,.946,z),Vector3(.224,.076,.224),"rod")
  r.put(wood,Vector3(side*5.52,top,.047),Vector3(.495,.138,11.392))
  for x in [5.695,5.343]:
   r.put(edge,Vector3(side*x,top+.071,.047),Vector3(.034,.028,11.402))
  for z in range(-5,6,1):
   r.put(bead,Vector3(side*5.521,top+.062,z),Vector3(.134,.04,.134),"rod")
   r.put(inset,Vector3(side*5.521,top+.08,z),Vector3(.08,.019,.08),"rod")
  r.put(wood,Vector3(side*4.92,top,-5.505),Vector3(1.56,.135,.257))
  r.put(edge,Vector3(side*4.923,top+.063,-5.512),Vector3(1.536,.039,.066))
 r.put(wood,Vector3(0,top,5.562),Vector3(10.884,.138,.422))
 for z in [5.423,5.699]:
  r.put(edge,Vector3(0,top+.074,z),Vector3(10.883,.036,.033))
 for x in range(-5,6,1):
  r.put(bead,Vector3(x,top+.075,5.562),Vector3(.136,.046,.136),"rod")
  r.put(inset,Vector3(x,top+.091,5.562),Vector3(.08,.029,.08),"rod")

 # The close side of the housing has six recessed panels either side of a
 # brass braid. Each pinned stile meets the lip at the top.
 var field=r.mat("59321f","wood_table_001",.07)
 for axis in [Vector3.BACK,Vector3.RIGHT,Vector3.LEFT]:
  var along=axis.cross(Vector3.UP)
  var base=axis*5.79+Vector3.UP*top*.5
  var normal=axis.abs()
  var width=along.abs()
  r.put(field,base,width*11.675+Vector3.UP*top+normal*.117)
  for y in [.176,top-.21]:
   r.put(bead,base+Vector3.UP*(y-top*.5)+axis*.056,width*11.75+Vector3.UP*.058+normal*.068)
  for k in range(-6,7):
   var at=base+along*(k*.967)
   r.put(wood,at+axis*.092,normal*.128+width*.154+Vector3.UP*top)
   r.put(bead,at+axis*.153,normal*.041+width*.056+Vector3.UP*top)
   if k==6:continue
   var inlay=at+along*.4835
   r.put(inset,inlay+axis*.032,normal*.075+width*.806+Vector3.UP*1.921)
   r.put(polished,inlay+axis*.063,normal*.083+width*.653+Vector3.UP*1.768)
   r.put(wood,inlay+axis*.103,normal*.04+width*.484+Vector3.UP*1.631)
   r.put(bead,inlay+axis*.146,Vector3(.14,.193,.14),"orb")
  for level in [.0,top-.08]:
   r.put(wood,base+axis*.027+Vector3.UP*(level-top*.5),normal*.25+width*11.767+Vector3.UP*.18)

# Offline floor model. Cut the construction at a true level datum, also
# through the batched ironwork, without moving a single piece of furniture.
var floor_limit=2.554
var plinth_box=AABB(Vector3(-5.73,-.076,-8.47),Vector3(11.46,2.63,14.21))
var clipped={}
var colours={}
var section="""
 vec3 modelPoint=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
 if (abs(modelPoint.x)>5.738 || modelPoint.z>5.744 || modelPoint.y>SECTION_HEIGHT ||
     (modelPoint.y>2.554 && (modelPoint.x<1.68 || modelPoint.z<-.45 ||
                            modelPoint.x>5.306 || modelPoint.z>5.23 ||
                            (modelPoint.z>3.614 && modelPoint.y>4.616))) ||
     modelPoint.y<-.076 || modelPoint.z< -8.472 ||
     (modelPoint.z< -5.585 && abs(modelPoint.x)>4.117))discard;
"""
func smith(material):
 if material==null:return null
 if colours.has(material):return colours[material]
 if material is ShaderMaterial:
  var program=material.shader
  if program==null:return material
  if program in clipped:return material
  var source=program.code
  var start=source.find("void fragment(")
  if start<0:return material
  var index=source.find("{",start)
  if index<0:return material
  program.code=source.insert(index+1,section)
  clipped[program]=true
  print("CUT ",program.resource_path)
  return material
 if !material is StandardMaterial3D:return material
 var tint=ShaderMaterial.new()
 if !clipped.has("flat"):
  var program=Shader.new()
  program.code="""shader_type spatial;
uniform vec4 dye : source_color;
uniform vec4 shine : source_color;
uniform float gleam;
uniform float grit;
uniform sampler2D wood : source_color,filter_linear_mipmap_anisotropic,repeat_enable,hint_default_white;
uniform float pitch;
void fragment(){"""+section+"""
 vec3 n=abs(mat3(INV_VIEW_MATRIX)*NORMAL);
 n=n*n*n;
 n/=max(dot(n,vec3(1.)),.001);
 vec3 point=modelPoint*pitch;
 vec3 wax=n.y*texture(wood,point.xz).rgb+n.x*texture(wood,point.zy).rgb+n.z*texture(wood,point.xy).rgb;
 ALBEDO=dye.rgb*wax;
 METALLIC=gleam;
 ROUGHNESS=grit;
 EMISSION=shine.rgb;
}
"""
  clipped["flat"]=program
 tint.shader=clipped["flat"]
 tint.set_shader_parameter("dye",material.albedo_color)
 tint.set_shader_parameter("shine",material.emission*material.emission_energy_multiplier if material.emission_enabled else Color.BLACK)
 tint.set_shader_parameter("gleam",material.metallic)
 tint.set_shader_parameter("grit",material.roughness)
 if material.albedo_texture:tint.set_shader_parameter("wood",material.albedo_texture)
 tint.set_shader_parameter("pitch",material.uv1_scale.x)
 colours[material]=tint
 return tint

func chisel(tree):
 for child in tree.get_children():
  if child is Node3D:chisel(child)
 if !(tree is MeshInstance3D or tree is MultiMeshInstance3D):return
 if !tree.is_visible_in_tree():return
 var bounds=tree.global_transform*tree.get_aabb()
 if !bounds.intersects(plinth_box) or bounds.size.length()>70:
  tree.hide()
  return
 if tree.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
  tree.hide()
  return
 if tree.material_override!=null:
  tree.material_override=smith(tree.material_override)
 elif tree is MeshInstance3D and tree.mesh:
  for s in tree.mesh.get_surface_count():
   var previous=tree.get_active_material(s)
   if previous:tree.set_surface_override_material(s,smith(previous))
 elif tree is MultiMeshInstance3D and tree.multimesh:
  var m=tree.multimesh.mesh
  if m and m.get_surface_count()>0:tree.material_override=smith(m.surface_get_material(0))

func frame_floor(r):
 if OS.get_cmdline_user_args().has("--upper"):floor_limit=5.277
 plinth_box.size.y=floor_limit+.076
 section=section.replace("SECTION_HEIGHT",str(floor_limit))
 chisel(r)
 plinth(r,2.554)
 r.get_viewport().transparent_bg=true
 var env=r.get_viewport().find_world_3d().environment
 env.fog_enabled=false
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color(0,0,0,0)
 env.glow_enabled=false
 env.ambient_light_energy*=1.34
 print("Section materials ",clipped.size()," palette ",colours.size())
 var fill=DirectionalLight3D.new()
 r.add_child(fill)
 fill.light_energy=.385
 fill.light_color=Color("ffdcad")
 fill.rotation=Vector3(-.89,1.123,.0)

# The miniature takes its bearings from the actual floor, including both
# landings. The following camera only runs on an isolated gallery seat.
func miniature(r,folder):
 var screen=r.get_viewport()
 var place=Vector3(0,0,-1.285)
 r.handle_command("lectern off")
 r.clock_mode=1
 r.air.mode=1
 r.clock_min=-1
 r.cycle_sky()
 r.navigator.hours.update(true)
 r.blaze.animate(.68)
 frame_floor(r)
 var angle=Vector3(.25,1.,.492).normalized()
 r.cam.look_at_from_position(place+angle*17,place,Vector3.FORWARD)
 r.cam.set_orthogonal(15.23,8.,43.)
 r.cam.h_offset=0.
 r.cam.v_offset=0.
 for k in 5:await RenderingServer.frame_post_draw
 var label="upperfloor" if OS.get_cmdline_user_args().has("--upper") else "mainfloor"
 var err=screen.get_texture().get_image().save_png(folder+"/"+label+".png")
 var points=[]
 var projection=[]
 for p in [Vector3.ZERO,Vector3.RIGHT,Vector3.UP,Vector3.BACK]:
  var q=r.cam.unproject_position(p)/screen.get_visible_rect().size
  projection.append([q.x,q.y])
 print("PLATE ",label," ",projection)
 # In the same order as the names in Folio. The sixth place keeps the
 # reader's position, supplied live. Two close pairs use offset heads.
 var anchors=[
  Vector3(0,1.,-.29),Vector3(0,.12,-7.28),
  Vector3(-4.338,1.,.1),Vector3(4.89,1.49,-1.75),
  Vector3(-.13,.134,3.561),Vector3(0,0,2.25),
  Vector3(3.543,2.097,4.19),Vector3(.0,1.95,5.256),
  Vector3(2.77,1.05,-3.69),Vector3(-2.73,1.05,-3.69),
  Vector3(4.01,3.4,.187),Vector3(4.848,4.819,1.438),
  Vector3(.047,1.335,-5.074),Vector3(3.866,.892,1.138)]
 for dot in anchors:
  var xy=r.cam.unproject_position(dot)/screen.get_visible_rect().size
  points.append([xy.x,xy.y])
 print("PINS ",label," ",points)
 print("VIEW ",label," valid=",err==OK)
