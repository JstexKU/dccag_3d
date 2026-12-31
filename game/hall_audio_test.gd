extends "res://halls_review.gd"

func palm(a,side):
 var hand=a["wrist"+side]
 if hand.mesh.has_meta("grasp"):return a.Spine.to_local(hand.global_position)
 return a.Spine.to_local(hand.to_global(hand.get_aabb().get_center()))

func run():
 game.menu=false
 game.process_mode=Node.PROCESS_MODE_INHERIT
 game.set_process(false)
 game.step("new42")
 game.command("city")
 game.audio_probe=true
 if game.bank.is_empty():game.load_bank()
 game.sfx_on=true
 game.muted=false
 game.paused=false
 game.prefs_ui.values[3]=75
 var scene=game.district
 for n in 9:
  game.command("walk"+str(n))
  for j in 160:
   if game.s.visit:break
   game.step("tick")
  assert(game.s.visit and game.s.phase==n)
  scene.hour=14.
  scene.update_world(0.)
  var sound=scene.rooms.sound
  assert(sound.players.size()==4)
  var ref=weakref(sound.players[0])
  game.paused=true
  sound.frame(scene,scene.rooms,game.t+4.,false)
  assert(not sound.players[0].playing)
  game.paused=false
  sound.frame(scene,scene.rooms,game.t+4.,false)
  assert(sound.players[0].playing and sound.players[1].playing)
  assert(sound.players[0].stream in game.bank["hall"+str(n)])
  var db=sound.players[0].volume_db
  game.prefs_ui.values[3]=0
  game.apply_levels()
  assert(sound.players[0].volume_db< -90.)
  game.prefs_ui.values[3]=75
  game.apply_levels()
  assert(is_equal_approx(db,sound.players[0].volume_db))
  if n==5:
   sound.frame(scene,scene.rooms,game.t+4.1,true)
   assert(sound.players[2].stream in game.bank.anvil)
  if n==3:
   assert(game.now=="inn")
   var revision=int(game.s.city.revision)
   var gold=game.s.gold
   var deal="deal 1 1 0 840 0 "+str(revision)
   game.test=false
   var voice=game.voice
   game.step(deal)
   assert(game.s.city.revision==revision+1 and game.s.gold==gold,game.s.result)
   assert(game.voices[voice].stream in game.bank.seal)
   assert(game.voice==(voice+1)%game.voices.size())
   voice=game.voice
   game.step(deal)
   assert(game.voice==voice and game.s.city.revision==revision+1)
   game.test=true
   print("DEAL PASS free contract, single cue, stale offer silent")
   scene.hour=19.
   scene.update_world(0.)
   assert(game.now=="inn" and not scene.actors[11].root.visible)
   scene.update_world(.45)
   var start=scene.actors[11].root.position
   assert(scene.actors[11].root.visible and not scene.actors[12].root.visible)
   scene.update_world(.3)
   assert(scene.actors[11].root.position.x>start.x and game.now=="inn")
   for frame in 38:scene.update_world(.1)
   assert(game.now=="minstrel" and scene.actors[13].root.visible)
   for index in 3:
    var player_actor=scene.actors[11+index]
    var position=player_actor.root.position
    assert(Vector2(position.x,position.z).is_equal_approx(scene.daily.STAGE[index]))
    assert(player_actor.root.basis.z.normalized().x>.75)
    assert(scene.daily.trio.props[index].get_parent()==player_actor.Spine)
   var trio=scene.daily.trio
   for beat in [0.,PI*.5,PI,TAU]:
    for k in 3:trio.play(scene.actors[11+k],k,beat,1.)
    var lute=trio.props[0]
    var flute=trio.props[2]
    var left=lute.transform.affine_inverse()*palm(scene.actors[11],"L")
    var right=lute.transform.affine_inverse()*palm(scene.actors[11],"R")
    assert(absf(left.x+.287)<.055 and absf(left.z-.33)<.018)
    assert(absf(right.x-.105)<.02 and absf(right.z-.405)<.018)
    for side in ["L","R"]:
     var grip=flute.transform.affine_inverse()*palm(scene.actors[13],side)
     assert(Vector2(grip.x,grip.y).length()<.064 and grip.z>.13 and grip.z<.4)
    if beat==0. or beat==TAU:
     var strike=palm(scene.actors[12],"L" if beat==0. else "R")
     assert(absf(strike.y-.261)<.016)
   for title in ["ferryman","copper_reel","minstrel"]:
    game.mix_frame(.02)
    var player=game.tracks[game.now]
    player.seek(player.stream.get_length()-2.)
    await create_timer(.08).timeout
    game.mix_frame(.02)
    assert(game.now==title,game.now)
    for frame in 32:game.mix_frame(.1)
   scene.hour=1.1
   scene.update_world(.8)
   assert(scene.actors[11].root.visible and scene.actors[12].root.position.z<scene.daily.STAGE[1].y)
   for frame in 44:scene.update_world(.1)
   assert(game.now=="inn" and not scene.actors[11].root.visible)
   assert(scene.daily.trio.props.is_empty())
   print("TAVERN PASS entrance, playlist, departure")
  await physics_frame
  game.command("back")
  scene.update_world(0.)
  assert(ref.get_ref()==null and sound.players.is_empty())
  print("AUDIO PASS ",NAMES[n])
 assert(game.paving(Vector2(16,50))=="timber")
 assert(game.paving(Vector2(45,50))=="stone")
 for f in scene.Layout.plan.fountains:
  game.street_sound(Vector2(f[0]+1,f[1]))
  assert(game.ambience=="fountain")
 game.street_sound(Vector2(16,50))
 assert(game.ambience=="river")
 game.change_score()
 assert(game.ambience=="streets")
 scene.hour=20.
 for i in 120:game.mix_frame(.02)
 assert(game.now=="nightwatch" and game.room_gain<.04)
 scene.hour=8.
 for i in 150:game.mix_frame(.02)
 print("CITY AUDIO PASS bridges, six fountains, river, night and dawn")
 assert(is_equal_approx(game.gains.town,.28))
 for key in ["market","forge","market","minstrel","town","fight","deep","fight","town"]:
  var previous=game.gains.duplicate()
  game.now=key
  game.danger=.7
  game.mix_frame(0.)
  for k in previous:assert(is_equal_approx(game.gains[k],previous[k]))
  for frame in 17:
   game.mix_frame(.025)
   var power=0.
   for k in game.score_fade.weights:power+=game.gains[k]*game.gains[k]
   assert(is_equal_approx(power,.28*.28))
 for i in 120:game.mix_frame(.025)
 for k in game.tracks:
  assert(game.tracks[k].playing==(k in ["town","streets"]))
  game.tracks[k].stop()
 print("MIX PASS interrupted fades, reversals, constant power, stems stopped")
 await create_timer(.48).timeout
 quit()
