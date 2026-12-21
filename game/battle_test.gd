extends SceneTree
var game
func _initialize():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 game.test=true
 game.set_process(false)
 call_deferred("run")

func run():
 var recordings=[]
 for rate in [1,3]:
  game.start=true
  game.menu=false
  game.speed=rate
  game.step("new42")
  game.command("go")
  var logbook=[]
  var tested=false
  for i in 550:
   game.step("tick")
   logbook.append([game.s.sequence,game.s.get("events"),game.s.queue,game.s.gold,game.s.steps])
   if not game.action.is_empty():
    game.t=game.action.at+game.action.duration*.48
    game.district.update_world(0.)
    assert(game.action.has("impact"))
    game._process(0.)
    assert(not game.action.has("impact"))
    if not tested:
     game.demo_key(KEY_L)
     assert(game.journal and game.paused)
     var old=game.t
     game._process(.5)
     assert(game.t==old)
     await process_frame
     await process_frame
     game.demo_key(KEY_ESCAPE)
     assert(not game.journal and not game.paused)
     game.demo_key(KEY_P)
     game.demo_key(KEY_L)
     game.demo_key(KEY_L)
     assert(game.paused)
     game.demo_key(KEY_P)
     tested=true
    game.t=game.action.at+game.action.duration*1.1
   if game.s.dead:break
  assert(tested and game.s.history.size()<=64)
  recordings.append(logbook)
 assert(recordings[0]==recordings[1])
 print("Battle timing PASS x1 / x3  ",recordings[0].size()," commands, journal pause and impact")
 quit()
