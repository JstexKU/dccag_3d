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
 game.command("city")
 for pair in [[0,0],[180,2],[200,4],[800,6],[2500,8],[6000,10],[12000,12]]:
  game.s.journey.investment=pair[0]
  game.district.update_world(.01)
  assert(game.district.standards.get_child_count()==pair[1])
 game.command("walk4")
 for i in 150:
  if game.s.visit:break
  game.step("tick")
 assert(game.s.visit and game.s.phase==4)
 game.trading=true
 for n in 3:game.demo_key(KEY_DOWN)
 assert(game.s.shop.sel==3)
 game.demo_key(KEY_ENTER)
 assert("Дозор" in game.s.journey.task)
 for n in 4:game.demo_key(KEY_DOWN)
 game.demo_key(KEY_ENTER)
 assert("Повторите" in game.s.result)
 game.demo_key(KEY_ENTER)
 assert(game.s.journey.task=="")
 game.start=true
 game.step("new42")
 game.command("go")
 for n in 4000:
  game.step("tick")
  if game.s.journey.paid:break
 assert(game.s.journey.paid==1)
 game.s.journey.summary=true
 var old_t=game.t
 game._process(.5)
 assert(game.cycle_panel() and game.t==old_t)
 game.demo_key(KEY_ENTER)
 assert(not game.cycle_panel())
 print("Journey PASS · 7 city states, guild keys, refusal, automatic payment, summary input")
 quit()
