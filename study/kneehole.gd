extends RefCounted
# Everything above this carcase is the working book, inkwell, light,
# secret drawer, old correspondence and writing board.
static func install(r):
 var assembly=preload("res://carven.gd")
 if !assembly.new().build(r,"res://banks.oak"):
  push_error("Missing kneehole desk")
 var m=ShaderMaterial.new()
 m.shader=preload("res://rivercarving.gdshader")
 m.set_shader_parameter("relief",preload("res://rivercarving.png"))
 r.air.joinery.append(m)
 if !assembly.new().build(r,"res://riverpanels.oak",m):
  push_error("Missing carved river panels")
