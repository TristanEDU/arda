extends RefCounted

# A short, explicitly requested listen while the study itself has yielded
# focus. Reuse the current source, with a separate decoder and clock.
var player=AudioStreamPlayer.new()
var channel=-1
var gain=.0
var envelope=1.
var trail:Tween

func mount(room):
 room.add_child(player)
 player.finished.connect(stop)

func stop():
 if trail:
  trail.kill()
  trail=null
 player.stop()
 player.volume_db=-100.
 channel=-1
 gain=.0

func fade(value):
 envelope=value
 player.volume_db=linear_to_db(maxf(.00001,gain*envelope))

func adjust(room):
 if channel<0:return
 # An opt-in change of background ambience can bring back the real bed
 # while a sample is running. Let the original take over immediately.
 if channel==1 or channel==3:
  var bed=room.sounds[channel-1]
  if bed.playing and !bed.stream_paused and bed.volume_db> -90:
   stop()
   return
 var source=.42 if channel==0 else room.levels[channel-1]
 if channel==3:
  # A player can start between two mix ticks. Respect it immediately.
  var duck=.06 if room.music_elsewhere and room.duck_music else 1.
  source*=minf(room.media_gain,duck)
 gain=room.world_gain*source
 if room.locked or room.quitting or room.mute or gain<=.0:
  stop()
  return
 fade(envelope)

func listen(room,which):
 stop()
 if which<0 or which>room.sounds.size():return
 channel=which
 var bed=which==1 or which==3
 envelope=.0001 if bed else 1.
 adjust(room)
 if channel<0:return
 var original=room.sounds[which-1] if which>0 else null
 player.stream=original.stream if original else preload("res://detent.ogg")
 var offset=minf(5.6,player.stream.get_length()*.2) if bed else .0
 if bed:
  trail=player.create_tween()
  trail.tween_method(fade,.0001,1.,.143)
  trail.tween_interval(2.13)
  trail.tween_method(fade,1.,.0001,.34)
  trail.tween_callback(stop)
 player.play(offset)

func verify(room):
 if AudioServer.get_driver_name()!="Dummy":return false
 var original=room.levels.duplicate()
 var surface=room.world_gain
 var score=room.score
 var clock=[score.position,score.current,score.remaining,score.started]
 var result=true
 room.mix_audio(false)
 for i in 6:
  room.handle_command("hear "+str(i))
  result=result and channel==i and player.playing and gain>0.
  if i:result=result and player.stream==room.sounds[i-1].stream
  if i==3:
   var level=gain
   room.handle_command("playing")
   adjust(room)
   result=result and is_equal_approx(level*.06,gain)
   room.handle_command("paused")
   adjust(room)
   result=result and is_equal_approx(level,gain)
  room.handle_command("hear -1")
  result=result and channel==-1 and !player.playing
 room.handle_command("hear 1")
 await player.get_tree().create_timer(.35).timeout
 result=result and player.playing and player.volume_db> -80
 await player.get_tree().create_timer(2.48).timeout
 result=result and channel==-1 and !player.playing
 room.sounds[0].play()
 room.mix_audio(false)
 room.handle_command("hear 1")
 result=result and player.playing
 room.handle_command("background")
 result=result and channel==-1 and !player.playing and !room.sounds[0].stream_paused
 room.handle_command("hear 1")
 result=result and channel==-1 and !player.playing
 room.handle_command("background")
 room.sounds[0].stop()
 room.handle_command("hear 3")
 room.toggle_audio()
 result=result and !player.playing
 room.handle_command("hear 4")
 result=result and channel==-1
 room.toggle_audio()
 room.handle_command("hear 2")
 room.handle_command("hibernate")
 result=result and channel==-1 and player.volume_db< -90
 room.handle_command("hear 1")
 result=result and channel==-1
 room.handle_command("awaken")
 room.handle_command("hear 5")
 room.handle_command("gain 5 0")
 result=result and !player.playing
 room.handle_command("gain 5 "+str(roundi(original[4]*100.)))
 for request in ["hear 9","hear 1 1","hear unknown"]:
  room.handle_command(request)
  result=result and channel==-1
 result=result and clock==[score.position,score.current,score.remaining,score.started]
 result=result and is_equal_approx(room.world_gain,surface)
 for i in original.size():result=result and is_equal_approx(original[i],room.levels[i])
 room.mix_audio(true)
 print("Independent listening ",result)
 return result
