extends RefCounted
# Clouds precede the rain. Falling water ends under its parent cloud,
# followed by thinning mist, a patch of sunlight and a slow-drying sill.
var veil=0.
var cloud=0.
var rain=0.
var ground=0.
var gust=0.
var initialized=false
var front=Vector2.ZERO
var ceiling=0.
var breeze=0.

func set_front(target,instant=false):
 front=target
 # Even the first light rain must fall from a bank thick enough to
 # shut out direct sunlight. Mist alone can glow in filtered light.
 ceiling=clampf(front.x*.62+smoothstep(.926,.999,front.x)*.285+front.y*.095,0.,1.)
 breeze=.53*ceiling+.47*front.y
 if instant or !initialized:
  initialized=true
  veil=front.x
  cloud=ceiling
  rain=front.y
  ground=rain
  gust=breeze

# The chosen position of the sky dial and the actual weather can differ
# for several seconds. Describe conditions on the balcony as it changes.
func phase():
 if !initialized:return ""
 if rain>front.y+.035:return "Rain easing"
 if rain+.035<front.y:return "Clouds gathering" if rain<.015 else "Rain building"
 if cloud>ceiling+.025 or veil>front.x+.06:return "Clearing"
 if cloud+.025<ceiling or veil+.06<front.x:return "Mist gathering"
 if ground>rain+.09:return "Stones drying"
 return ""

func sunlight():
 return 1.-smoothstep(.066,.738,cloud)

func advance(dt):
 if cloud==ceiling and veil==front.x and rain==front.y and ground==rain and gust==breeze:return false
 # Preserve the sequence after a covered interval without simulating
 # every missed render. A minute is enough to dry the stone fully.
 var seconds=minf(dt,60.)
 while seconds>0.:
  var span=minf(seconds,.1)
  seconds-=span
  var low=minf(.901,cloud) if rain>.0001 else .0
  cloud=move_toward(cloud,maxf(ceiling,low),span*(.181 if ceiling>cloud else .137))
  veil=move_toward(veil,front.x,span*(.144 if front.x>veil else .087))
  var shelter=smoothstep(.747,.901,cloud)
  # When clearing, no fresh precipitation can outlast the cloud above.
  var next=front.y*shelter
  rain=move_toward(rain,next,span*(.318 if next>rain else .34))
  ground=move_toward(ground,rain,span*(.216 if rain>ground else .043))
  gust=move_toward(gust,breeze,span*(.243 if breeze>gust else .107))
 return true
