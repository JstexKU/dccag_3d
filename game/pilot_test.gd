extends SceneTree
var game
func _initialize():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 game.test=true
 game.set_process(false)
 call_deferred("run")

func run():
 game.menu=false
 game.start=true
 game.step("new42")
 game.command("go")
 game.demo_key(KEY_T)
 assert(game.pilot_open and game.pilot_data.rows.size()==12)
 var now=game.t
 game._process(.5)
 assert(game.t==now)
 game.demo_key(KEY_1)
 assert(game.pilot_data.profile==0)
 for i in 9:game.demo_key(KEY_DOWN)
 for i in 5:game.demo_key(KEY_RIGHT)
 game.demo_key(KEY_DOWN)
 game.demo_key(KEY_RIGHT)
 game.demo_key(KEY_3)
 assert(game.pilot_data.profile==2 and game.pilot_data.rows[9].value=="50" and game.pilot_data.rows[10].value=="1")
 game.demo_key(KEY_2)
 await process_frame
 await process_frame
 game.demo_key(KEY_ESCAPE)
 assert(not game.pilot_open)
 for i in 2000:
  game.step("tick")
  if game.s.town and game.s.visit and game.s.phase==8:break
 assert(game.s.town and game.s.visit)
 game.demo_key(KEY_T)
 assert(game.pilot_data.history and game.pilot_data.spent<=1)
 game.demo_key(KEY_PAGEDOWN)
 await process_frame
 await process_frame
 print("Pilot PASS · 12 controls, 3 presets, decisions ",game.pilot_data.history.size()," paid ",game.pilot_data.spent)
 game.demo_key(KEY_T)
 quit()
