extends RefCounted
# Altitude of the distant ridge, measured on the unlit mountain panorama.
# Register the clouds to the same spherical coordinates as the mountains.
const RIDGE=[
 [0,112],[48,67],[109,102],[146,80],[177,111],[196,102],[228,135],
 [247,130],[284,155],[312,150],[349,179],[376,169],[397,181],[441,164],
 [498,204],[528,185],[551,196],[564,183],[573,191],[599,173],[634,187],
 [657,179],[698,204],[743,190],[764,199],[777,194],[803,209],[832,201],
 [853,184],[878,207],[898,204],[946,186],[963,191],[992,176],[1017,190],
 [1048,205],[1086,211],[1111,208],[1154,196],[1194,169],[1215,164],[1257,143],
 [1276,122],[1310,130],[1354,119],[1378,142],[1395,151],[1426,163],[1457,174],
 [1512,153],[1561,200],[1582,209],[1625,205],[1640,190],[1665,193],[1710,161],
 [1737,125],[1751,128],[1777,114],[1800,123],[1831,103],[1860,111],[1889,93],[1921,102]
]

static func mount(material):
 if DisplayServer.get_name()=="headless":return
 var f=FileAccess.open("res://stratus.field",FileAccess.READ)
 if !f or f.get_buffer(4).get_string_from_ascii()!="CLD1":
  push_error("Missing cloud field. Rebuild with tools/skyfield.cpp.")
  return
 var size=128
 var plane=2*size*size
 var data=f.get_buffer(f.get_length()-4).decompress(size*plane,FileAccess.COMPRESSION_ZSTD)
 f.close()
 if data.size()!=size*plane:
  push_error("Incomplete cloud field")
  return
 var layers:Array[Image]=[]
 for z in size:
  layers.append(Image.create_from_data(size,size,false,Image.FORMAT_RG8,data.slice(z*plane,(z+1)*plane)))
 var texture=ImageTexture3D.new()
 if texture.create(Image.FORMAT_RG8,size,size,size,false,layers)!=OK:
  push_error("Could not create cloud texture")
  return
 var limit=Image.create(1921,1,false,Image.FORMAT_RF)
 var edge=1
 for x in limit.get_width():
  while x>RIDGE[edge][0]:edge+=1
  var a=RIDGE[edge-1]
  var b=RIDGE[edge]
  var t=float(x-a[0])/float(b[0]-a[0])
  limit.set_pixel(x,0,Color(lerpf(a[1],b[1],t)/819.,0.,0.))
 material.set_shader_parameter("strata",texture)
 material.set_shader_parameter("snow_line",ImageTexture.create_from_image(limit))
 material.set_shader_parameter("has_clouds",true)
