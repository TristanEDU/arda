extends RefCounted
# Only exported recordings. The transport follows time spent in the room.
# No timer runs in a hidden study and nothing writes to the system mix.
const PIECES=["River Hall","The First Leaf","Old Ink"]
const PATHS=["vales","48s","ink"]
const PAUSES=[48.,69.,27.]
var player:AudioStreamPlayer
var current=0
var position=0.
var remaining=0.
var started=false
var listening=false
signal changed

func bind(song:AudioStreamPlayer,settings:ConfigFile,hour):
 player=song
 player.finished.connect(finished)
 var first=2 if hour<8 else (1 if hour<16 else 0)
 current=clampi(settings.get_value("study","piece",first),0,PIECES.size()-1)
 set_piece()
 position=clampf(float(settings.get_value("study","offset",0.)),0.,player.stream.get_length()-.1)
 remaining=clampf(float(settings.get_value("study","rest",0.)),0.,75.)

func set_piece():
 started=false
 position=0.
 player.stream=load("res://"+PATHS[current]+".ogg")
 player.stream.loop=false

func next_piece(silence=0.):
 player.stop()
 current=(current+1)%PIECES.size()
 remaining=silence
 set_piece()
 changed.emit()

func finished():
 next_piece(PAUSES[current])

func tick(dt):
 if !listening or started:return
 if remaining>0.:
  remaining=maxf(0.,remaining-dt)
  if remaining>0.:return
 player.play(position)
 started=true
 changed.emit()

func focus(active):
 listening=active
 if started:player.stream_paused=!active

func save(settings:ConfigFile):
 settings.set_value("study","piece",current)
 settings.set_value("study","offset",player.get_playback_position() if started else position)
 settings.set_value("study","rest",remaining)

func caption():
 return ("After a pause  ·  " if remaining>0. else "")+PIECES[current]

# Use the real decoder with Godot's silent test device. Seek near the end so
# natural completion, the pause and the next file all happen within this test.
func verify(tree):
 var ok=player.stream!=null and !player.stream.loop
 player.volume_db=-100.
 remaining=0.
 var first=current
 for i in PIECES.size():
  ok=ok and player.stream.get_length()>43.
  position=player.stream.get_length()-.19
  focus(false)
  tick(.6)
  ok=ok and !started
  focus(true)
  tick(.2)
  ok=ok and started and player.playing
  focus(false)
  await tree.create_timer(.38).timeout
  ok=ok and started and player.stream_paused
  focus(true)
  await tree.create_timer(.63).timeout
  ok=ok and current==(first+i+1)%PIECES.size() and remaining>20. and !started
  var break_time=remaining
  focus(false)
  tick(110.)
  ok=ok and remaining==break_time and !started
  var prefs=ConfigFile.new()
  save(prefs)
  ok=ok and prefs.get_value("study","piece")==current and prefs.get_value("study","rest")==remaining
  focus(true)
  tick(remaining-.1)
  ok=ok and !started
  remaining=0.
 print("Sound transport passed ",ok)
 return ok
